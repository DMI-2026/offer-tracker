// apps/api/test/historial.test.js
// GET /api/productos/:id/historial lee el historial real (historial.json, el
// mismo que genera scripts/actualizar-ofertas.mjs para la web). Nada se
// inventa: sin archivo o sin serie, la lista va vacía y la fuente lo dice.
const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { crearApp } = require('../src/app');
const productosServicio = require('../src/servicios/productosServicio');

const FIXTURE = path.join(__dirname, 'ayudas', 'historial.json');
const INEXISTENTE = path.join(os.tmpdir(), 'caza-no-existe', 'historial.json');

describe('obtenerHistorial (historial.json real)', () => {
  test('devuelve la serie del producto por su clave, con fecha y precio', async () => {
    const resultado = await productosServicio.obtenerHistorial('1216073', { ruta: FIXTURE });
    assert.equal(resultado.fuente, 'historial-real');
    assert.equal(resultado.actualizadoEn, '2026-12-05T12:00:00.000Z');
    assert.deepEqual(resultado.historial, [
      { fecha: '2026-12-03', precioCentavos: 110000 },
      { fecha: '2026-12-04', precioCentavos: 105000 },
      { fecha: '2026-12-05', precioCentavos: 99900 },
    ]);
  });

  test('acepta el id de oferta de /api/productos (r<n>-<clave>)', async () => {
    const resultado = await productosServicio.obtenerHistorial('r7-1216073', { ruta: FIXTURE });
    assert.equal(resultado.historial.length, 3);
  });

  test('acepta el id estable de oferta (po-<clave>, M-09)', async () => {
    const resultado = await productosServicio.obtenerHistorial('po-1216073', { ruta: FIXTURE });
    assert.equal(resultado.historial.length, 3);
  });

  test('descarta puntos mal formados', async () => {
    const resultado = await productosServicio.obtenerHistorial('1216074', { ruta: FIXTURE });
    assert.deepEqual(resultado.historial, [
      { fecha: '2026-12-03', precioCentavos: 252000 },
      { fecha: '2026-12-05', precioCentavos: 249900 },
    ]);
  });

  test('sin serie para el producto: lista vacía, también para el antiguo prod-001', async () => {
    for (const id of ['no-existe', 'prod-001', '__proto__', 'constructor']) {
      const resultado = await productosServicio.obtenerHistorial(id, { ruta: FIXTURE });
      assert.equal(resultado.fuente, 'sin-historial', id);
      assert.deepEqual(resultado.historial, [], id);
    }
  });

  test('sin archivo o con archivo dañado: lista vacía y fuente sin-historial', async () => {
    const sinArchivo = await productosServicio.obtenerHistorial('1216073', { ruta: INEXISTENTE });
    assert.deepEqual(sinArchivo, { fuente: 'sin-historial', historial: [] });

    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'caza-hist-'));
    try {
      const danado = path.join(dir, 'historial.json');
      fs.writeFileSync(danado, '{ esto no es json');
      const resultado = await productosServicio.obtenerHistorial('1216073', { ruta: danado });
      assert.deepEqual(resultado, { fuente: 'sin-historial', historial: [] });
      fs.writeFileSync(danado, JSON.stringify({ series: [1, 2] }));
      const sinSeries = await productosServicio.obtenerHistorial('0', { ruta: danado });
      assert.deepEqual(sinSeries, { fuente: 'sin-historial', historial: [] });
    } finally {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  });

  test('recarga el archivo cuando cambia su fecha de modificación (mtime)', async () => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'caza-hist-'));
    try {
      const ruta = path.join(dir, 'historial.json');
      const escribir = (precio, segundos) => {
        fs.writeFileSync(ruta, JSON.stringify({ series: { 5: [{ d: '2026-12-01', p: precio }] } }));
        const fecha = new Date(Date.UTC(2026, 11, 1, 0, 0, segundos));
        fs.utimesSync(ruta, fecha, fecha);
      };
      escribir(1000, 0);
      assert.equal((await productosServicio.obtenerHistorial('5', { ruta })).historial[0].precioCentavos, 1000);
      escribir(2000, 30);
      assert.equal((await productosServicio.obtenerHistorial('5', { ruta })).historial[0].precioCentavos, 2000);
    } finally {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  });
});

describe('GET /api/productos/:id/historial', () => {
  let servidores = [];

  async function levantar(rutaHistorial) {
    const app = crearApp({
      opcionesProveedor: { formato: 'generico', url: '' },
      limites: { global: 1000, productos: 1000, alertas: 1000, auth: 1000 },
      rutaHistorial,
    });
    const servidor = await new Promise((resolve) => {
      const s = app.listen(0, () => resolve(s));
    });
    servidores.push(servidor);
    return `http://127.0.0.1:${servidor.address().port}/api/productos`;
  }

  after(async () => {
    await Promise.all(servidores.map((s) => new Promise((resolve) => s.close(resolve))));
    servidores = [];
  });

  test('responde la serie real con su fuente', async () => {
    const base = await levantar(FIXTURE);
    const res = await fetch(`${base}/1216073/historial`);
    assert.equal(res.status, 200);
    const datos = await res.json();
    assert.equal(datos.productoId, '1216073');
    assert.equal(datos.fuente, 'historial-real');
    assert.equal(datos.historial.length, 3);
  });

  test('prod-001 ya no devuelve una serie inventada', async () => {
    const base = await levantar(FIXTURE);
    const datos = await (await fetch(`${base}/prod-001/historial`)).json();
    assert.deepEqual(datos, { productoId: 'prod-001', fuente: 'sin-historial', historial: [] });
  });

  test('sin archivo responde 200 con lista vacía y fuente honesta', async () => {
    const base = await levantar(INEXISTENTE);
    const res = await fetch(`${base}/1216073/historial`);
    assert.equal(res.status, 200);
    assert.deepEqual(await res.json(), {
      productoId: '1216073',
      fuente: 'sin-historial',
      historial: [],
    });
  });
});
