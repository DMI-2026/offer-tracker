/* Pruebas del normalizador de ofertas reales (issue #52).
 *
 * Las pruebas básicas de precioACentavos, mapearItem y parsearFeed ya viven
 * en apps/web/tests/ofertas.test.js. Este archivo cubre lo que faltaba:
 * actualizarHistorial y los casos límite del feed (límite, formatos alternos
 * e imágenes inseguras). No hace red y escribe en una carpeta temporal.
 */
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import {
  actualizarHistorial,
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
  assert.equal(oferta.id, 'r3-123456');
  assert.equal(oferta.moneda, 'MXN');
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
