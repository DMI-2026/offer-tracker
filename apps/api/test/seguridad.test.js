const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { crearApp } = require('../src/app');

describe('seguridad HTTP', () => {
  let servidor;
  let base;

  before(async () => {
    const app = crearApp({ limites: { global: 100, productos: 1, alertas: 1 } });
    await new Promise((resolve) => {
      servidor = app.listen(0, () => {
        base = `http://127.0.0.1:${servidor.address().port}`;
        resolve();
      });
    });
  });

  after(async () => {
    await new Promise((resolve) => servidor.close(resolve));
  });

  test('cabeceras de seguridad y sin x-powered-by', async () => {
    const res = await fetch(`${base}/api/salud`);
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('x-powered-by'), null);
    assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
    assert.equal(res.headers.get('x-frame-options'), 'DENY');
    assert.match(res.headers.get('content-security-policy') || '', /default-src 'none'/);
  });

  test('CORS solo devuelve el origen permitido', async () => {
    const ok = await fetch(`${base}/api/salud`, {
      headers: { Origin: 'https://dmi-2026.github.io' },
    });
    assert.equal(ok.headers.get('access-control-allow-origin'), 'https://dmi-2026.github.io');
    const mal = await fetch(`${base}/api/salud`, {
      headers: { Origin: 'https://sitio-malicioso.example' },
    });
    assert.equal(mal.headers.get('access-control-allow-origin'), null);
  });

  test('un token sin configuración de Firebase responde 500, no 401', async () => {
    const anterior = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    delete process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    const app = crearApp({ limites: { global: 100, productos: 1, alertas: 100 } });
    const s = await new Promise((resolve) => {
      const servidorPrueba = app.listen(0, () => resolve(servidorPrueba));
    });
    const puerto = s.address().port;
    const res = await fetch(`http://127.0.0.1:${puerto}/api/alertas`, {
      headers: { Authorization: 'Bearer token' },
    });
    assert.equal(res.status, 500);
    await new Promise((resolve) => s.close(resolve));
    if (anterior !== undefined) process.env.FIREBASE_SERVICE_ACCOUNT_JSON = anterior;
  });

  test('404 en JSON y rate limit 429', async () => {
    const perdida = await fetch(`${base}/api/no-existe`);
    assert.equal(perdida.status, 404);
    assert.equal((await perdida.json()).error, 'Ruta no encontrada.');

    const primera = await fetch(`${base}/api/productos?q=audifonos`);
    assert.equal(primera.status, 200);
    const segunda = await fetch(`${base}/api/productos?q=audifonos`);
    assert.equal(segunda.status, 429);
    assert.ok(segunda.headers.get('retry-after'));
  });
});
