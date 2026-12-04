// apps/web/tests/cuentas.test.js
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const Cuentas = require('../js/cuentas.js');

function almacenFalso(inicial) {
  let valor = inicial;
  return {
    getItem: () => valor,
    setItem: (clave, dato) => { valor = dato; },
    valor: () => valor,
  };
}

describe('cuentas: almacenamiento defensivo', () => {
  test('JSON corrupto o null devuelve un objeto vacío', () => {
    const almacen = Cuentas.crearAlmacen(almacenFalso('null'));
    assert.deepEqual(almacen.leer(), {});
    const roto = Cuentas.crearAlmacen(almacenFalso('{no-json'));
    assert.deepEqual(roto.leer(), {});
  });

  test('guardar no propaga errores de cuota', () => {
    const almacen = {
      getItem: () => '{}',
      setItem: () => { throw new Error('QuotaExceededError'); },
    };
    const caja = Cuentas.crearAlmacen(almacen);
    assert.doesNotThrow(() => caja.guardar({ favoritos: [] }));
  });

  test('favoritos alternan sin mutar la lista original', () => {
    const original = ['a'];
    const nuevo = Cuentas.alternarFavorito(original, 'b');
    assert.deepEqual(original, ['a']);
    assert.deepEqual(nuevo, ['a', 'b']);
    assert.deepEqual(Cuentas.alternarFavorito(nuevo, 'a'), ['b']);
  });
});

describe('cuentas: alertas', () => {
  test('el tope local es 100', () => {
    assert.equal(Cuentas.MAX_ALERTAS, 100);
    assert.equal(Cuentas.puedeAgregarAlerta(new Array(99).fill({})), true);
    assert.equal(Cuentas.puedeAgregarAlerta(new Array(100).fill({})), false);
    assert.equal(Cuentas.puedeAgregarAlerta(undefined), true);
  });

  test('agregarAlerta coloca la nueva al inicio y activa por defecto', () => {
    const lista = Cuentas.agregarAlerta([], { id: 'a1', productoId: 'p1', objetivo: 100 });
    assert.equal(lista.length, 1);
    assert.equal(lista[0].activa, true);
    assert.equal(lista[0].notificada, false);
  });

  test('existeAlerta distingue monto y producto', () => {
    const lista = [{ productoId: 'p1', objetivo: 100 }];
    assert.equal(Cuentas.existeAlerta(lista, 'p1', 100), true);
    assert.equal(Cuentas.existeAlerta(lista, 'p1', 200), false);
    assert.equal(Cuentas.existeAlerta(lista, 'p2', 100), false);
  });
});
