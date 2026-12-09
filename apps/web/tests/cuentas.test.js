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

  test('guardarSeguro dice si cupo (#116: la foto local no debe perderse en silencio)', () => {
    const lleno = Cuentas.crearAlmacen({
      getItem: () => '{}',
      setItem: () => { throw new Error('QuotaExceededError'); },
    });
    assert.equal(lleno.guardarSeguro({ reportes: [] }), false);
    const normal = almacenFalso('{}');
    assert.equal(Cuentas.crearAlmacen(normal).guardarSeguro({ a: 1 }), true);
    assert.equal(normal.valor(), '{"a":1}');
    assert.equal(Cuentas.crearAlmacen(null).guardarSeguro({}), false);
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

describe('#52: cuentas, casos que faltaban', () => {
  test('guardar y leer usan la misma clave (por defecto cazaofertas.v1)', () => {
    const claves = [];
    let guardado = null;
    const storage = {
      getItem: (clave) => {
        claves.push(`get:${clave}`);
        return guardado;
      },
      setItem: (clave, dato) => {
        claves.push(`set:${clave}`);
        guardado = dato;
      },
    };
    const almacen = Cuentas.crearAlmacen(storage);
    const datos = { favoritos: ['p1'], alertas: [] };

    assert.deepEqual(almacen.guardar(datos), datos);
    assert.deepEqual(almacen.leer(), datos);
    assert.deepEqual(claves, ['set:cazaofertas.v1', 'get:cazaofertas.v1']);
    Cuentas.crearAlmacen(storage, 'otra').leer();
    assert.equal(claves.at(-1), 'get:otra');
  });

  test('sin almacenamiento lee vacío y guardar devuelve los datos', () => {
    const almacen = Cuentas.crearAlmacen(null);
    assert.deepEqual(almacen.leer(), {});
    assert.deepEqual(almacen.guardar({ a: 1 }), { a: 1 });
  });

  test('esFavorito', () => {
    assert.equal(Cuentas.esFavorito(['p1', 'p2'], 'p2'), true);
    assert.equal(Cuentas.esFavorito(['p1'], 'p3'), false);
  });

  test('pausar conserva el aviso; reactivar lo reinicia para volver a avisar', () => {
    const original = [
      { id: 'a1', activa: true, notificada: true },
      { id: 'a2', activa: false, notificada: true },
    ];

    const pausada = Cuentas.alternarAlerta(original, 'a1');
    const reactivada = Cuentas.alternarAlerta(original, 'a2');

    assert.deepEqual(pausada, [
      { id: 'a1', activa: false, notificada: true },
      { id: 'a2', activa: false, notificada: true },
    ]);
    assert.deepEqual(reactivada[1], { id: 'a2', activa: true, notificada: false });
    assert.deepEqual(original[0], { id: 'a1', activa: true, notificada: true });
  });

  test('eliminarAlerta quita solo esa alerta sin mutar la lista', () => {
    const original = [{ id: 'a1' }, { id: 'a2' }];
    assert.deepEqual(Cuentas.eliminarAlerta(original, 'a1'), [{ id: 'a2' }]);
    assert.deepEqual(Cuentas.eliminarAlerta(original, 'x'), original);
    assert.equal(original.length, 2);
  });

  test('puedeAgregarAlerta acepta una lista ausente', () => {
    assert.equal(Cuentas.puedeAgregarAlerta(undefined), true);
  });
});

describe('cuentas: migración a id estable (#109)', () => {
  test('real-rN-clave pasa a real-clave sin duplicar ni mutar la entrada', () => {
    const entrada = {
      favoritos: ['real-r2-55', 'real-r9-55', 'real-77'],
      alertas: [{ id: 'a1', productoId: 'real-r2-55', objetivo: 100 }],
      snapshots: { 'real-r2-55': { id: 'real-r2-55', nombre: 'TV' } },
    };
    const copia = JSON.parse(JSON.stringify(entrada));
    const r = Cuentas.migrarGuardados(entrada);
    assert.deepEqual(r.favoritos, ['real-55', 'real-77']);
    assert.deepEqual(r.alertas, [{ id: 'a1', productoId: 'real-55', objetivo: 100 }]);
    assert.deepEqual(r.snapshots, { 'real-55': { id: 'real-55', nombre: 'TV' } });
    assert.equal(r.cambio, true);
    assert.deepEqual(entrada, copia);
  });

  test('datos ya migrados no cambian; entrada vacía o rota da listas vacías', () => {
    const r = Cuentas.migrarGuardados({ favoritos: ['real-55'], alertas: [], snapshots: {} });
    assert.equal(r.cambio, false);
    assert.deepEqual(Cuentas.migrarGuardados(null).favoritos, []);
    assert.deepEqual(Cuentas.migrarGuardados({ favoritos: 'x', alertas: [null] }).alertas, []);
  });

  test('descarta los productos del catálogo de ejemplo', () => {
    const r = Cuentas.migrarGuardados({ favoritos: ['p01'], alertas: [{ productoId: 'p03' }], snapshots: { p01: {} } });
    assert.deepEqual([r.favoritos, r.alertas, r.snapshots], [[], [], {}]);
  });
});
