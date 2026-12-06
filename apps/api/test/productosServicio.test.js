// apps/api/test/productosServicio.test.js
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const productosServicio = require('../src/servicios/productosServicio');

describe('productosServicio', () => {
  describe('buscarOfertas', () => {
    test('devuelve lista vacía cuando la consulta es vacía o nula', () => {
      assert.deepEqual(productosServicio.buscarOfertas(''), []);
      assert.deepEqual(productosServicio.buscarOfertas('   '), []);
      assert.deepEqual(productosServicio.buscarOfertas(null), []);
      assert.deepEqual(productosServicio.buscarOfertas(undefined), []);
    });

    test('al buscar "audífonos" devuelve al menos 3 tiendas distintas (H-01 Criterio 1)', () => {
      const ofertas = productosServicio.buscarOfertas('audífonos');
      assert.ok(ofertas.length >= 3, 'Debe devolver al menos 3 ofertas');

      const tiendas = new Set(ofertas.map((o) => o.tienda));
      assert.ok(tiendas.size >= 3, 'Debe haber al menos 3 tiendas distintas');
    });

    test('funciona sin importar acentos o mayúsculas ("AUDIFONOS")', () => {
      const ofertasConAcento = productosServicio.buscarOfertas('audífonos');
      const ofertasSinAcento = productosServicio.buscarOfertas('audifonos');
      const ofertasMayusculas = productosServicio.buscarOfertas('AUDIFONOS');

      assert.ok(ofertasConAcento.length > 0);
      assert.deepEqual(ofertasSinAcento, ofertasConAcento);
      assert.deepEqual(ofertasMayusculas, ofertasConAcento);
    });

    test('las ofertas están ordenadas de menor a mayor precio (H-01)', () => {
      const ofertas = productosServicio.buscarOfertas('audífonos');
      for (let i = 0; i < ofertas.length - 1; i++) {
        assert.ok(
          ofertas[i].precioCentavos <= ofertas[i + 1].precioCentavos,
          `La oferta ${ofertas[i].tienda} ($${ofertas[i].precioCentavos}) debería ser menor o igual a ${ofertas[i + 1].tienda} ($${ofertas[i + 1].precioCentavos})`
        );
      }
    });

    test('cada oferta cumple con el modelo de datos (M-01: precio en centavos enteros y moneda MXN)', () => {
      const ofertas = productosServicio.buscarOfertas('audífonos');
      for (const oferta of ofertas) {
        assert.match(oferta.id, /^prod-[0-9]{3}$/);
        assert.equal(typeof oferta.nombre, 'string');
        assert.ok(oferta.nombre.length >= 2, 'Debe tener nombre');
        assert.equal(typeof oferta.tienda, 'string');
        assert.ok(oferta.tienda.length >= 2, 'Debe tener tienda');
        assert.ok(Number.isInteger(oferta.precioCentavos), 'precioCentavos debe ser un entero');
        assert.ok(oferta.precioCentavos > 0, 'precioCentavos debe ser mayor a 0');
        assert.equal(oferta.moneda, 'MXN', 'La moneda por defecto debe ser MXN');
        assert.ok(!Number.isNaN(Date.parse(oferta.actualizadoEn)), 'actualizadoEn debe ser una fecha');
      }
    });
  });

  describe('obtenerHistorial', () => {
    test('devuelve el historial para un producto existente', () => {
      const historial = productosServicio.obtenerHistorial('prod-001');
      assert.ok(Array.isArray(historial));
      assert.ok(historial.length > 0);
      assert.match(historial[0].fecha, /^[0-9]{4}-[0-9]{2}-[0-9]{2}/);
      assert.ok(Number.isInteger(historial[0].precioCentavos));
    });

    test('devuelve lista vacía para un producto inexistente (H-02 Criterio 2)', () => {
      const historial = productosServicio.obtenerHistorial('no-existe');
      assert.deepEqual(historial, []);
    });
  });
});

