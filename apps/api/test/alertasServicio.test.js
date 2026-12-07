// apps/api/test/alertasServicio.test.js
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const { crearServicioAlertas } = require('../src/servicios/alertasServicio');
const { crearRepositorioAlertas } = require('../src/db/alertasRepositorio');

// Repositorio en memoria explícito: ALERTAS_DB o ALERTAS_JSON del ambiente no
// cambian el resultado (#52).
const alertasServicio = crearServicioAlertas({
  repositorio: crearRepositorioAlertas({ db: null, rutaArchivo: '' }),
});

describe('alertasServicio', () => {
  describe('crearAlerta', () => {
    test('crea una alerta válida en la primera ranura libre (C-21) y estado activa (M-03)', async () => {
      const alerta = await alertasServicio.crearAlerta({
        usuarioId: 'usr-123',
        productoId: 'prod-001',
        montoObjetivoCentavos: 40000,
      });

      assert.equal(alerta.id, 'usr-123_0');
      assert.equal(alerta.usuarioId, 'usr-123');
      assert.equal(alerta.productoId, 'prod-001');
      assert.equal(alerta.montoObjetivoCentavos, 40000);
      assert.equal(alerta.moneda, 'MXN');
      assert.equal(alerta.estado, 'activa');
      assert.equal(new Date(alerta.creadoEn).toISOString(), alerta.creadoEn);
    });

    test('falla si productoId no se especifica', async () => {
      await assert.rejects(
        () => alertasServicio.crearAlerta({ usuarioId: 'usr-123', montoObjetivoCentavos: 30000 }),
        /producto debe tener entre/
      );
    });

    test('falla si productoId supera el máximo o tiene caracteres de control', async () => {
      await assert.rejects(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'x'.repeat(121),
            montoObjetivoCentavos: 30000,
          }),
        /producto debe tener entre/
      );
      await assert.rejects(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod\u0000-001',
            montoObjetivoCentavos: 30000,
          }),
        /caracteres inválidos/
      );
    });

    test('falla si la moneda no tiene 3 letras', async () => {
      await assert.rejects(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod-001',
            montoObjetivoCentavos: 30000,
            moneda: 'MX',
          }),
        /moneda debe tener 3 letras/
      );
    });

    test('falla si montoObjetivoCentavos no es un entero positivo (M-01)', async () => {
      await assert.rejects(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod-001',
            montoObjetivoCentavos: -100,
          }),
        /precio debe ser un entero positivo/
      );

      await assert.rejects(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod-001',
            montoObjetivoCentavos: 450.5,
          }),
        /precio debe ser un entero positivo/
      );

      await assert.rejects(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod-001',
            montoObjetivoCentavos: Infinity,
          }),
        /precio debe ser un entero positivo/
      );
    });
  });
});

