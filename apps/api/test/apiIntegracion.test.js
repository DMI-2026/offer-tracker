// apps/api/test/apiIntegracion.test.js
const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { crearApp } = require('../src/app');

// Verificador falso: S4 se prueba sin Firebase real.
const app = crearApp({
  // Prueba determinista: sin proveedor externo, usa el catálogo simulado.
  opcionesProveedor: { formato: 'generico', url: '' },
  verificarToken: async (token) => {
    if (token === 'token-sin-verificar') {
      return { uid: 'usr-nuevo', correo: 'nuevo@example.com', correoVerificado: false };
    }
    if (token !== 'token-valido') throw new Error('Token inválido');
    return { uid: 'usr-test', correo: 'usuario@example.com', correoVerificado: true };
  },
});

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
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer token-valido',
      },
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
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer token-valido',
      },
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

  test('sin token no se pueden consultar ni crear alertas (S4)', async () => {
    const get = await fetch(`${urlBase}/api/alertas`);
    assert.equal(get.status, 401);
    const post = await fetch(`${urlBase}/api/alertas`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ productoId: 'prod-001', montoObjetivoCentavos: 1 }),
    });
    assert.equal(post.status, 401);
  });

  test('crear alertas exige correo verificado; consultarlas no', async () => {
    const post = await fetch(`${urlBase}/api/alertas`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer token-sin-verificar',
      },
      body: JSON.stringify({ productoId: 'prod-001', montoObjetivoCentavos: 42000 }),
    });
    assert.equal(post.status, 403);
    assert.deepEqual(await post.json(), {
      error: 'Verifica tu correo para crear alertas.',
      codigo: 'CORREO_NO_VERIFICADO',
    });

    const get = await fetch(`${urlBase}/api/alertas`, {
      headers: { Authorization: 'Bearer token-sin-verificar' },
    });
    assert.equal(get.status, 200);
    assert.deepEqual(await get.json(), { total: 0, alertas: [] });
  });

  test('GET /api/alertas solo devuelve las alertas del token (S4)', async () => {
    const res = await fetch(`${urlBase}/api/alertas`, {
      headers: { Authorization: 'Bearer token-valido' },
    });
    assert.equal(res.status, 200);
    const datos = await res.json();
    assert.ok(datos.alertas.every((a) => a.usuarioId === 'usr-test'));
  });
});

