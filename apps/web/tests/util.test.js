const test = require('node:test');
const assert = require('node:assert');
const { pesos, hace, diferencia } = require('../js/util.js');

test('pesos formatea centavos con separador de miles', () => {
  assert.strictEqual(pesos(0), '$0');
  assert.strictEqual(pesos(129900), '$1,299');
  assert.strictEqual(pesos(1149900), '$11,499');
  assert.strictEqual(pesos(129950), '$1,300');
});

test('hace describe minutos, horas y días', () => {
  assert.strictEqual(hace(25), 'hace 25 min');
  assert.strictEqual(hace(90), 'hace 1 h');
  assert.strictEqual(hace(3000), 'hace 2 días');
});

test('diferencia lleva signo', () => {
  assert.strictEqual(diferencia(2500), '+$25');
  assert.strictEqual(diferencia(-2500), '−$25');
});

test('plural concuerda con la cantidad (#109)', () => {
  const { plural } = require('../js/util.js');
  assert.strictEqual(plural(1, 'alerta'), '1 alerta');
  assert.strictEqual(plural(0, 'guardado'), '0 guardados');
  assert.strictEqual(plural(3, 'oferta'), '3 ofertas');
});
