// apps/api/test/apiIntegracion.test.js
const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const app = require('../src/app');

describe('API Integración HTTP', () => {
  let servidor;
  let urlBase;

  before(async () => {
    await new Promise((resolve) => {
      servidor = app.listen(0, () => {
        const { port } = servidor.address();
        urlBase = `http://127.0.0.1:${port}`;
        resolve();
      });
    });
  });

  after(async () => {
    await new Promise((resolve) => servidor.close(resolve));
  });

  test('GET /api/salud responde estado ok', async () => {
    const res = await fetch(`${urlBase}/api/salud`);
    assert.equal(res.status, 200);

    const datos = await res.json();
    assert.equal(datos.estado, 'ok');
    assert.equal(datos.servicio, 'cazaofertas-api');
  });

  test('GET /api/productos?q=audifonos devuelve lista de ofertas', async () => {
    const res = await fetch(`${urlBase}/api/productos?q=audifonos`);
    assert.equal(res.status, 200);

    const datos = await res.json();
    assert.equal(datos.consulta, 'audifonos');
    assert.ok(datos.total >= 3);
    assert.ok(Array.isArray(datos.ofertas));
  });

  test('GET /api/productos/:id/historial devuelve el historial', async () => {
    const res = await fetch(`${urlBase}/api/productos/prod-001/historial`);
    assert.equal(res.status, 200);

    const datos = await res.json();
    assert.equal(datos.productoId, 'prod-001');
    assert.ok(Array.isArray(datos.historial));
  });

  test('POST /api/alertas registra una alerta', async () => {
    const res = await fetch(`${urlBase}/api/alertas`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        usuarioId: 'usr-test',
        productoId: 'prod-001',
        montoObjetivoCentavos: 42000,
      }),
    });

    assert.equal(res.status, 201);
    const datos = await res.json();
    assert.equal(datos.mensaje, 'Alerta registrada con éxito');
    assert.equal(datos.alerta.montoObjetivoCentavos, 42000);
  });

  test('POST /api/alertas responde 400 ante datos inválidos', async () => {
    const res = await fetch(`${urlBase}/api/alertas`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        usuarioId: 'usr-test',
        // Falta productoId y montoObjetivoCentavos es inválido
        montoObjetivoCentavos: -10,
      }),
    });

    assert.equal(res.status, 400);
    const datos = await res.json();
    assert.ok(datos.error);
  });
});

