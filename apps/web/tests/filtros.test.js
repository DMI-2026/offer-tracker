const test = require('node:test');
const assert = require('node:assert');
const { filtrar, ordenar, buscar } = require('../js/filtros.js');
const { PRODUCTOS } = require('../js/datos.js');

// #52: se compara el conjunto exacto de ids contra la definición del filtro;
// un `every` sobre una lista vacía también pasaría.
const ids = (lista) => lista.map((p) => p.id).sort();
const minimo = (p) => Math.min(...p.ofertas.map((o) => o.precio));
function esperado(condicion) {
  const lista = ids(PRODUCTOS.filter(condicion));
  assert.ok(lista.length > 0, 'el catálogo debe tener casos para este filtro');
  return lista;
}

test('busca sin acentos ni mayúsculas', () => {
  const r = filtrar(PRODUCTOS, { consulta: 'audifonos' });
  assert.ok(r.length >= 1);
  assert.ok(r.some((p) => p.id === 'p01'));
  assert.ok(r.every((p) => p.categoria === 'Audio'));
});

test('filtra por categoría', () => {
  const r = filtrar(PRODUCTOS, { categoria: 'Audio' });
  assert.deepStrictEqual(ids(r), esperado((p) => p.categoria === 'Audio'));
});

test('filtra por rango de precio', () => {
  const r = filtrar(PRODUCTOS, { precio: 'bajo' });
  assert.deepStrictEqual(ids(r), esperado((p) => minimo(p) <= 100000));
});

test('filtra por tienda', () => {
  const r = filtrar(PRODUCTOS, { tiendas: ['liverpool'] });
  assert.deepStrictEqual(ids(r), esperado((p) => p.ofertas.some((o) => o.t === 'liverpool')));
});

test('ordena por precio ascendente', () => {
  const r = ordenar(PRODUCTOS, 'precio');
  assert.deepStrictEqual(ids(r), ids(PRODUCTOS));
  for (let i = 1; i < r.length; i++) {
    const a = Math.min(...r[i - 1].ofertas.map((o) => o.precio));
    const b = Math.min(...r[i].ofertas.map((o) => o.precio));
    assert.ok(a <= b);
  }
});

test('buscar combina filtros y orden', () => {
  const r = buscar(PRODUCTOS, { categoria: 'Tecnología', orden: 'precio' });
  assert.deepStrictEqual(ids(r), esperado((p) => p.categoria === 'Tecnología'));
  assert.deepStrictEqual(r.map(minimo), r.map(minimo).sort((a, b) => a - b));
});
