const test = require('node:test');
const assert = require('node:assert');
const { filtrar, ordenar, buscar } = require('../js/filtros.js');
const { PRODUCTOS } = require('../js/datos.js');

test('busca sin acentos ni mayúsculas', () => {
  const r = filtrar(PRODUCTOS, { consulta: 'audifonos' });
  assert.ok(r.length >= 1);
  assert.ok(r.some((p) => p.id === 'p01'));
  assert.ok(r.every((p) => p.categoria === 'Audio'));
});

test('filtra por categoría', () => {
  const r = filtrar(PRODUCTOS, { categoria: 'Audio' });
  assert.ok(r.every((p) => p.categoria === 'Audio'));
});

test('filtra por rango de precio', () => {
  const r = filtrar(PRODUCTOS, { precio: 'bajo' });
  assert.ok(r.every((p) => Math.min(...p.ofertas.map((o) => o.precio)) <= 100000));
});

test('filtra por tienda', () => {
  const r = filtrar(PRODUCTOS, { tiendas: ['liverpool'] });
  assert.ok(r.every((p) => p.ofertas.some((o) => o.t === 'liverpool')));
});

test('ordena por precio ascendente', () => {
  const r = ordenar(PRODUCTOS, 'precio');
  for (let i = 1; i < r.length; i++) {
    const a = Math.min(...r[i - 1].ofertas.map((o) => o.precio));
    const b = Math.min(...r[i].ofertas.map((o) => o.precio));
    assert.ok(a <= b);
  }
});

test('buscar combina filtros y orden', () => {
  const r = buscar(PRODUCTOS, { categoria: 'Tecnología', orden: 'precio' });
  assert.ok(r.length >= 1);
  assert.ok(r.every((p) => p.categoria === 'Tecnología'));
});
