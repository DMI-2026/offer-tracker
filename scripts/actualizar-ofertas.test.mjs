/* Pruebas del normalizador de ofertas reales (issue #52).
 *
 * Las pruebas básicas de precioACentavos, mapearItem y parsearFeed ya viven
 * en apps/web/tests/ofertas.test.js. Este archivo cubre lo que faltaba:
 * actualizarHistorial y los casos límite del feed (límite, formatos alternos
 * e imágenes inseguras). No hace red y escribe en una carpeta temporal.
 */
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import {
  actualizarHistorial,
  guardarOfertas,
  mapearItem,
  parsearFeed,
  precioACentavos,
} from './actualizar-ofertas.mjs';

function crearItem({
  titulo = 'Audífonos Bluetooth',
  enlace = 'https://www.promodescuentos.com/ofertas/audifonos-123456',
  tienda = 'Amazon',
  precio = '1,299.00',
  imagen = 'https://m.media-amazon.com/images/I/audifonos.jpg',
  fecha = 'Wed, 03 Dec 2026 10:00:00 +0000',
} = {}) {
  const merchant = tienda
    ? `<pepper:merchant id="1" name="${tienda}" price="${precio}" />`
    : '';
  return [
    '<item>',
    `<title><![CDATA[${titulo}]]></title>`,
    `<link>${enlace}</link>`,
    '<category><![CDATA[Tecnología]]></category>',
    `<pubDate>${fecha}</pubDate>`,
    merchant,
    `<media:content url="${imagen}" />`,
    '</item>',
  ].join('');
}

function feed(...items) {
  return `<?xml version="1.0"?><rss><channel>${items.join('')}</channel></rss>`;
}

test('precioACentavos entiende separadores alternos y rechaza valores no positivos', () => {
  assert.equal(precioACentavos('$1.319,50'), 131950);
  assert.equal(precioACentavos('1.319.000'), 131900000);
  assert.equal(precioACentavos('$0.00'), null);
  assert.equal(precioACentavos('gratis'), null);
});

test('mapearItem calcula la clave y el id que usa el historial', () => {
  const oferta = mapearItem(crearItem(), 2);

  assert.equal(oferta.clave, '123456');
  // #109: antes era 'r3-123456' (con la posición en el feed) y cambiaba en
  // cada actualización; guardados y alertas no encontraban la oferta.
  assert.equal(oferta.id, 'po-123456');
  assert.equal(oferta.moneda, 'MXN');
});

test('mapearItem da el mismo id a la misma oferta en cualquier posición (#109)', () => {
  assert.equal(mapearItem(crearItem(), 0).id, mapearItem(crearItem(), 7).id);
});

test('mapearItem descarta imágenes que no son https', () => {
  assert.equal(mapearItem(crearItem({ imagen: 'http://inseguro.test/foto.jpg' }), 0), null);
});

test('parsearFeed respeta el límite de ofertas', () => {
  const xml = feed(
    crearItem({ enlace: 'https://www.promodescuentos.com/ofertas/uno-1' }),
    crearItem({ enlace: 'https://www.promodescuentos.com/ofertas/dos-2' })
  );

  assert.equal(parsearFeed(xml, 1).length, 1);
});

test('parsearFeed devuelve una lista vacía si no hay ítems', () => {
  assert.deepEqual(parsearFeed(feed()), []);
  assert.deepEqual(parsearFeed(''), []);
});

test('actualizarHistorial guarda un punto por día y no reescribe si no cambió', async () => {
  const carpeta = await mkdtemp(join(tmpdir(), 'cazaofertas-historial-'));
  const ruta = join(carpeta, 'historial.json');

  try {
    const oferta = { clave: '123456', precioCentavos: 131900 };
    const serie = await actualizarHistorial([oferta], ruta);

    assert.equal(serie['123456'].length, 1);
    assert.equal(serie['123456'][0].p, 131900);

    const primeraLectura = await readFile(ruta, 'utf8');
    await actualizarHistorial([oferta], ruta);
    const segundaLectura = await readFile(ruta, 'utf8');

    assert.equal(segundaLectura, primeraLectura);
  } finally {
    await rm(carpeta, { recursive: true, force: true });
  }
});

test('actualizarHistorial actualiza el precio del mismo día', async () => {
  const carpeta = await mkdtemp(join(tmpdir(), 'cazaofertas-historial-'));
  const ruta = join(carpeta, 'historial.json');

  try {
    await actualizarHistorial([{ clave: '123456', precioCentavos: 131900 }], ruta);
    const serie = await actualizarHistorial([{ clave: '123456', precioCentavos: 119900 }], ruta);

    assert.equal(serie['123456'].length, 1);
    assert.equal(serie['123456'][0].p, 119900);
  } finally {
    await rm(carpeta, { recursive: true, force: true });
  }
});

// El archivo, no solo el valor devuelto: antes la serie previa se modificaba
// en su lugar, la comparación siempre daba «sin cambios» y el archivo nunca
// se volvía a escribir (0 de 26 ofertas publicadas tenían historial).
async function leerSeries(ruta) {
  return JSON.parse(await readFile(ruta, 'utf8')).series;
}

test('actualizarHistorial guarda en el archivo una oferta nueva', async () => {
  const carpeta = await mkdtemp(join(tmpdir(), 'cazaofertas-historial-'));
  const ruta = join(carpeta, 'historial.json');

  try {
    await actualizarHistorial([{ clave: 'a', precioCentavos: 100 }], ruta);
    await actualizarHistorial(
      [
        { clave: 'a', precioCentavos: 100 },
        { clave: 'b', precioCentavos: 250 },
      ],
      ruta
    );

    const hoy = new Date().toISOString().slice(0, 10);
    assert.deepEqual(await leerSeries(ruta), {
      a: [{ d: hoy, p: 100 }],
      b: [{ d: hoy, p: 250 }],
    });
  } finally {
    await rm(carpeta, { recursive: true, force: true });
  }
});

test('actualizarHistorial guarda en el archivo el cambio de precio del día', async () => {
  const carpeta = await mkdtemp(join(tmpdir(), 'cazaofertas-historial-'));
  const ruta = join(carpeta, 'historial.json');

  try {
    await actualizarHistorial([{ clave: 'a', precioCentavos: 100 }], ruta);
    await actualizarHistorial([{ clave: 'a', precioCentavos: 90 }], ruta);

    assert.equal((await leerSeries(ruta)).a.at(-1).p, 90);
  } finally {
    await rm(carpeta, { recursive: true, force: true });
  }
});

test('actualizarHistorial agrega un punto al día siguiente y conserva 60', async () => {
  const carpeta = await mkdtemp(join(tmpdir(), 'cazaofertas-historial-'));
  const ruta = join(carpeta, 'historial.json');
  const dias = Array.from({ length: 60 }, (_, i) => ({
    d: new Date(Date.UTC(2026, 0, 1 + i)).toISOString().slice(0, 10),
    p: 1000 + i,
  }));

  try {
    await writeFile(
      ruta,
      JSON.stringify({ actualizadoEn: '2026-03-01T00:00:00.000Z', series: { a: dias } })
    );
    await actualizarHistorial([{ clave: 'a', precioCentavos: 500 }], ruta);

    const serie = (await leerSeries(ruta)).a;
    assert.equal(serie.length, 60);
    assert.deepEqual(serie[0], dias[1]);
    assert.equal(serie.at(-1).p, 500);
  } finally {
    await rm(carpeta, { recursive: true, force: true });
  }
});

test('actualizarHistorial ignora ofertas sin clave o sin precio', async () => {
  const carpeta = await mkdtemp(join(tmpdir(), 'cazaofertas-historial-'));
  const ruta = join(carpeta, 'historial.json');

  try {
    const serie = await actualizarHistorial(
      [
        { clave: '', precioCentavos: 131900 },
        { clave: '123456', precioCentavos: 0 },
      ],
      ruta
    );

    assert.deepEqual(serie, {});
  } finally {
    await rm(carpeta, { recursive: true, force: true });
  }
});

// #45: una fecha mal formada no debe tirar todo el feed.
test('mapearItem tolera una fecha inválida y deja fecha en null', () => {
  const oferta = mapearItem(crearItem({ fecha: 'no-es-una-fecha' }), 0);
  assert.equal(oferta.fecha, null);
  assert.equal(oferta.titulo, 'Audífonos Bluetooth');
  assert.equal(oferta.precioCentavos, 129900);
});

test('parsearFeed conserva las ofertas válidas aunque una traiga fecha inválida', () => {
  const xml =
    '<rss><channel>' +
    '<item>' + crearItem({ fecha: '32/13/2026' }) + '</item>' +
    '<item>' + crearItem({ enlace: 'https://www.promodescuentos.com/ofertas/tv-777' }) + '</item>' +
    '</channel></rss>';
  const ofertas = parsearFeed(xml);
  assert.equal(ofertas.length, 2);
  assert.deepEqual(ofertas.map((o) => o.clave), ['123456', '777']);
  assert.equal(ofertas[0].fecha, null);
  assert.equal(ofertas[1].fecha, '2026-12-03T10:00:00.000Z');
});

// #45: si las ofertas no cambian, el archivo queda idéntico y el cron no
// hace commit (antes actualizadoEn cambiaba en cada corrida).
test('guardarOfertas no reescribe si las ofertas no cambiaron', async () => {
  const carpeta = await mkdtemp(join(tmpdir(), 'ofertas-'));
  try {
    const ruta = join(carpeta, 'ofertas.json');
    const ofertas = [mapearItem(crearItem(), 0)];

    assert.equal(await guardarOfertas(ofertas, ruta), true);
    const primero = await readFile(ruta, 'utf8');

    await new Promise((listo) => setTimeout(listo, 5));
    assert.equal(await guardarOfertas(ofertas, ruta), false);
    assert.equal(await readFile(ruta, 'utf8'), primero);

    const distintas = [mapearItem(crearItem({ precio: '999.00' }), 0)];
    assert.equal(await guardarOfertas(distintas, ruta), true);
    const segundo = JSON.parse(await readFile(ruta, 'utf8'));
    assert.equal(segundo.ofertas[0].precioCentavos, 99900);
    assert.equal(segundo.total, 1);
    assert.equal(segundo.fuente, 'Promodescuentos');
    assert.notEqual(segundo.actualizadoEn, JSON.parse(primero).actualizadoEn);
  } finally {
    await rm(carpeta, { recursive: true, force: true });
  }
});
