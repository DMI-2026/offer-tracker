const test = require('node:test');
const assert = require('node:assert');
const { precioMin, precioMax, mejor, ahorroPct, historial } = require('../js/estado.js');
const { PRODUCTOS } = require('../js/datos.js');

const producto = PRODUCTOS[0];

test('el mejor precio es el mínimo de las ofertas', () => {
  assert.strictEqual(precioMin(producto), 118900);
  assert.strictEqual(mejor(producto).t, 'mercado');
});

test('el ahorro se calcula contra la tienda más cara', () => {
  assert.strictEqual(precioMax(producto), 159900);
  assert.strictEqual(ahorroPct(producto), 26);
});

test('el historial tiene 30 puntos y termina en el precio actual', () => {
  const h = historial(producto);
  assert.strictEqual(h.length, 30);
  assert.strictEqual(h[29], precioMin(producto));
});

test('el historial es determinista', () => {
  assert.deepStrictEqual(historial(producto), historial(producto));
});
