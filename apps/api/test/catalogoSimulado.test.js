// apps/api/test/catalogoSimulado.test.js
// El catálogo de ejemplo es solo para desarrollo: cuando se sirve, la
// respuesta siempre lo dice (fuente catalogo-simulado + aviso). En producción
// nunca se sirve: sin ofertas.json válido la API responde 503 SIN_DATOS.
const { test, describe, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { crearApp } = require('../src/app');
const productosServicio = require('../src/servicios/productosServicio');

const INEXISTENTE = path.join(os.tmpdir(), 'caza-no-existe', 'ofertas.json');
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'caza-ofertas-'));
const DANADO = path.join(dir, 'ofertas.json');
fs.writeFileSync(DANADO, '{ "ofertas": ');

after(() => fs.rmSync(dir, { recursive: true, force: true }));

const PROMO = (rutaOfertas, extra = {}) => ({ formato: 'promodescuentos', rutaOfertas, ...extra });

describe('catálogo de ejemplo fuera de producción', () => {
  test('sin proveedor configurado: fuente catalogo-simulado y aviso explícito', async () => {
    const api = await productosServicio.buscarOfertasRemotas('audifonos', {
      formato: 'generico',
      url: '',
      produccion: false,
    });
    assert.equal(api.fuente, 'catalogo-simulado');
    assert.match(api.aviso, /ejemplo/i);
    assert.ok(api.ofertas.length >= 3);
  });

  test('sin ofertas.json o dañado: catálogo de ejemplo con aviso', async () => {
    for (const ruta of [INEXISTENTE, DANADO]) {
      const api = await productosServicio.buscarOfertasRemotas('audifonos', PROMO(ruta, { produccion: false }));
      assert.equal(api.fuente, 'catalogo-simulado');
      assert.match(api.aviso, /ejemplo/i);
    }
  });
});

describe('producción (NODE_ENV=production): nada inventado', () => {
  for (const [nombre, opciones] of [
    ['sin proveedor configurado', { formato: 'generico', url: '', produccion: true }],
    ['sin ofertas.json', PROMO(INEXISTENTE, { produccion: true })],
    ['ofertas.json dañado', PROMO(DANADO, { produccion: true })],
  ]) {
    test(`${nombre}: lanza 503 SIN_DATOS`, async () => {
      await assert.rejects(productosServicio.buscarOfertasRemotas('audifonos', opciones), (error) => {
        assert.equal(error.estado, 503);
        assert.equal(error.codigo, 'SIN_DATOS');
        return true;
      });
    });
  }

  test('lee NODE_ENV cuando no se indica produccion', async () => {
    const anterior = process.env.NODE_ENV;
    process.env.NODE_ENV = 'production';
    try {
      await assert.rejects(
        productosServicio.buscarOfertasRemotas('audifonos', PROMO(INEXISTENTE)),
        (error) => error.codigo === 'SIN_DATOS',
      );
    } finally {
      if (anterior === undefined) delete process.env.NODE_ENV;
      else process.env.NODE_ENV = anterior;
    }
  });

  test('GET /api/productos responde 503 SIN_DATOS con mensaje público y sin caché', async () => {
    const app = crearApp({
      opcionesProveedor: PROMO(INEXISTENTE, { produccion: true }),
      limites: { global: 1000, productos: 1000, alertas: 1000, auth: 1000 },
    });
    const servidor = await new Promise((resolve) => {
      const s = app.listen(0, () => resolve(s));
    });
    try {
      const res = await fetch(`http://127.0.0.1:${servidor.address().port}/api/productos?q=tv`);
      assert.equal(res.status, 503);
      assert.notEqual(res.headers.get('cache-control'), 'public, max-age=60, stale-while-revalidate=300');
      const datos = await res.json();
      assert.equal(datos.codigo, 'SIN_DATOS');
      assert.match(datos.error, /ofertas/i);
      assert.doesNotMatch(datos.error, /ENOENT|caza-no-existe|\.json/);
    } finally {
      await new Promise((resolve) => servidor.close(resolve));
    }
  });
});
