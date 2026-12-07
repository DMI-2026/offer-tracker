// apps/api/test/apiIntegracion.test.js
const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { crearApp } = require('../src/app');
const productosServicio = require('../src/servicios/productosServicio');
const { crearServicioAlertas } = require('../src/servicios/alertasServicio');
const { crearRepositorioAlertas } = require('../src/db/alertasRepositorio');

// Alerta de otra persona ya guardada: GET /api/alertas no debe devolverla.
const ALERTA_AJENA = {
  id: 'ajena-1',
  usuarioId: 'usr-otro',
  productoId: 'prod-002',
  montoObjetivoCentavos: 10000,
  moneda: 'MXN',
  estado: 'activa',
  creadoEn: '2026-12-01T10:00:00.000Z',
};

// Historial real de prueba (mismo formato que apps/web/datos/historial.json).
const HISTORIAL = path.join(__dirname, 'ayudas', 'historial.json');

// Verificador falso: S4 se prueba sin Firebase real.
const app = crearApp({
  // Prueba determinista: sin proveedor externo, usa el catálogo simulado
  // (fuera de producción).
  opcionesProveedor: { formato: 'generico', url: '', produccion: false },
  rutaHistorial: HISTORIAL,
  // Límites, repositorio y proveedor explícitos: el resultado no depende de
  // RATE_LIMIT_*, ALERTAS_DB ni ALERTAS_JSON del ambiente (#52).
  limites: { global: 1000, productos: 1000, alertas: 1000, auth: 1000 },
  alertas: crearServicioAlertas({
    repositorio: crearRepositorioAlertas({ db: null, rutaArchivo: '', iniciales: [ALERTA_AJENA] }),
  }),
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
    assert.equal(datos.fuente, 'catalogo-simulado');
    assert.deepEqual(datos.ofertas, productosServicio.buscarOfertas('audifonos'));
    assert.equal(datos.total, datos.ofertas.length);
    assert.ok(datos.total >= 3);
  });

  test('GET /api/productos/:id/historial devuelve el historial', async () => {
    const res = await fetch(`${urlBase}/api/productos/1216073/historial`);
    assert.equal(res.status, 200);

    const datos = await res.json();
    assert.equal(datos.productoId, '1216073');
    assert.equal(datos.fuente, 'historial-real');
    assert.deepEqual(
      datos.historial,
      (await productosServicio.obtenerHistorial('1216073', { ruta: HISTORIAL })).historial,
    );
    assert.ok(datos.historial.length > 0);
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
    // El dueño sale del token, no del usuarioId que manda el cliente (S4).
    assert.equal(datos.alerta.usuarioId, 'usr-test');
    assert.equal(datos.alerta.productoId, 'prod-001');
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
    assert.equal(datos.codigo, 'VALIDACION');
    assert.match(datos.error, /^El producto debe tener entre/);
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
    // Incluye la alerta creada arriba y nunca la de otra persona.
    assert.deepEqual(
      datos.alertas.map((a) => [a.usuarioId, a.productoId]),
      [['usr-test', 'prod-001']],
    );
    assert.equal(datos.total, 1);
  });
});

