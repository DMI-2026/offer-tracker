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
        /productoId es obligatorio/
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
        /montoObjetivoCentavos debe ser un entero positivo/
      );

      assert.throws(
        () =>
          alertasServicio.crearAlerta({
            usuarioId: 'usr-123',
            productoId: 'prod-001',
            montoObjetivoCentavos: 450.5,
          }),
        /montoObjetivoCentavos debe ser un entero positivo/
      );
    });
  });
});

