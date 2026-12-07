// apps/api/test/erroresPublicos.test.js
// Ningún error interno llega al cliente: solo los AppError públicos llevan su
// mensaje; cualquier otro error (TypeError, errores con estado sin ser
// AppError, AppError no públicos) responde un mensaje genérico por estado.
const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { crearApp } = require('../src/app');
const { respuestaDeError } = require('../src/seguridad');
const { AppError } = require('../src/dominio/errors');
const { crearServicioAlertas } = require('../src/servicios/alertasServicio');
const { crearRepositorioAlertas } = require('../src/db/alertasRepositorio');

describe('respuestaDeError', () => {
  test('un AppError público conserva estado, mensaje y código', () => {
    const error = new AppError('Máximo 50 alertas por usuario.', {
      estado: 409,
      codigo: 'LIMITE_ALERTAS',
    });
    assert.deepEqual(respuestaDeError(error), {
      estado: 409,
      cuerpo: { error: 'Máximo 50 alertas por usuario.', codigo: 'LIMITE_ALERTAS' },
    });
  });

  test('un TypeError no expone su mensaje', () => {
    const { estado, cuerpo } = respuestaDeError(new TypeError('productoId.trim is not a function'));
    assert.equal(estado, 500);
    assert.deepEqual(cuerpo, { error: 'Error interno.', codigo: 'ERROR' });
  });

  test('un error con estado que no es AppError responde el mensaje genérico del estado', () => {
    const error = Object.assign(new Error('detalle interno /ruta/secreta'), {
      estado: 400,
      codigo: 'INTERNO',
    });
    assert.deepEqual(respuestaDeError(error), {
      estado: 400,
      cuerpo: { error: 'Solicitud inválida.', codigo: 'ERROR' },
    });
    const tamano = Object.assign(new Error('request entity too large'), { status: 413 });
    assert.deepEqual(respuestaDeError(tamano).cuerpo.error, 'Solicitud inválida.');
  });

  test('un AppError no público responde genérico', () => {
    const error = new AppError('detalle interno', { estado: 503, codigo: 'X', publico: false });
    assert.deepEqual(respuestaDeError(error), {
      estado: 503,
      cuerpo: { error: 'Servicio no disponible. Intenta más tarde.', codigo: 'ERROR' },
    });
  });
});

describe('POST /api/alertas no filtra errores internos', () => {
  let servidor;
  let url;

  before(async () => {
    const app = crearApp({
      opcionesProveedor: { formato: 'generico', url: '' },
      limites: { global: 1000, productos: 1000, alertas: 1000, auth: 1000 },
      alertas: crearServicioAlertas({
        repositorio: crearRepositorioAlertas({ db: null, rutaArchivo: '' }),
      }),
      verificarToken: async () => ({ uid: 'usr-e', correo: 'e@example.com', correoVerificado: true }),
    });
    await new Promise((resolve) => {
      servidor = app.listen(0, resolve);
    });
    url = `http://127.0.0.1:${servidor.address().port}/api/alertas`;
  });

  after(async () => {
    await new Promise((resolve) => servidor.close(resolve));
  });

  async function crear(cuerpo) {
    const res = await fetch(url, {
      method: 'POST',
      headers: { Authorization: 'Bearer t', 'Content-Type': 'application/json' },
      body: JSON.stringify(cuerpo),
    });
    return { status: res.status, datos: await res.json() };
  }

  for (const [nombre, cuerpo] of [
    ['productoId numérico', { productoId: 12345, montoObjetivoCentavos: 1000 }],
    ['productoId objeto', { productoId: { a: 1 }, montoObjetivoCentavos: 1000 }],
    ['moneda arreglo', { productoId: 'Monitor', montoObjetivoCentavos: 1000, moneda: ['MXN'] }],
    ['moneda numérica', { productoId: 'Monitor', montoObjetivoCentavos: 1000, moneda: 123 }],
  ]) {
    test(`${nombre}: 400 VALIDACION sin detalles de JavaScript`, async () => {
      const { status, datos } = await crear(cuerpo);
      assert.equal(status, 400);
      assert.equal(datos.codigo, 'VALIDACION');
      assert.doesNotMatch(datos.error, /trim|is not a function|undefined|TypeError/);
    });
  }
});
