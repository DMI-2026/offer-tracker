// apps/api/test/alertasServicio.test.js
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const alertasServicio = require('../src/servicios/alertasServicio');

describe('alertasServicio', () => {
  describe('crearAlerta', () => {
    test('crea una alerta válida con identificador único y estado activa (M-03)', () => {
      const alerta = alertasServicio.crearAlerta({
        usuarioId: 'usr-123',
        productoId: 'prod-001',
        montoObjetivoCentavos: 40000,
      });

      assert.ok(alerta.id, 'Debe generar un UUID');
      assert.equal(alerta.usuarioId, 'usr-123');
      assert.equal(alerta.productoId, 'prod-001');
      assert.equal(alerta.montoObjetivoCentavos, 40000);
      assert.equal(alerta.moneda, 'MXN');
      assert.equal(alerta.estado, 'activa');
      assert.ok(alerta.creadoEn);
    });

    test('falla si productoId no se especifica', () => {
      assert.throws(
        () => alertasServicio.crearAlerta({ usuarioId: 'usr-123', montoObjetivoCentavos: 30000 }),
        /producto debe tener entre/
      );
    });

    test('falla si productoId supera el máximo o tiene caracteres de control', () => {
      assert.throws(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'x'.repeat(121),
            montoObjetivoCentavos: 30000,
          }),
        /producto debe tener entre/
      );
      assert.throws(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod\u0000-001',
            montoObjetivoCentavos: 30000,
          }),
        /caracteres inválidos/
      );
    });

    test('falla si la moneda no tiene 3 letras', () => {
      assert.throws(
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

    test('falla si montoObjetivoCentavos no es un entero positivo (M-01)', () => {
      assert.throws(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod-001',
            montoObjetivoCentavos: -100,
          }),
        /precio debe ser un entero positivo/
      );

      assert.throws(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod-001',
            montoObjetivoCentavos: 450.5,
          }),
        /precio debe ser un entero positivo/
      );

      assert.throws(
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

