// apps/web/tests/tiendas.test.js
// Un solo mapeo de tiendas para el feed y la API (#54).
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Tiendas = require('../js/dominio/tiendas.js');

function leer(relativo) {
  return fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
}

test('las tiendas conocidas usan la clave del catálogo sin importar mayúsculas o espacios', () => {
  assert.equal(Tiendas.claveTienda('Amazon'), 'amazon');
  assert.equal(Tiendas.claveTienda('  MERCADO LIBRE '), 'mercado');
  assert.equal(Tiendas.claveTienda('Walmart'), 'walmart');
  assert.equal(Tiendas.claveTienda('Coppel'), 'coppel');
});

test('cada tienda desconocida recibe su propia clave (antes varias compartían «tag»)', () => {
  const claves = ['Steam', 'Cyberpuerta', 'DDTech', 'Bodega Aurrera'].map(Tiendas.claveTienda);
  assert.deepEqual(claves, [
    'tienda-steam',
    'tienda-cyberpuerta',
    'tienda-ddtech',
    'tienda-bodega-aurrera',
  ]);
  assert.equal(new Set(claves).size, claves.length);
});

test('la clave no depende de acentos ni de símbolos', () => {
  assert.equal(Tiendas.claveTienda('Bodega Aurrerá'), 'tienda-bodega-aurrera');
  assert.equal(Tiendas.claveTienda('Office Depot®'), 'tienda-office-depot');
  assert.equal(Tiendas.claveTienda(''), 'tienda-sin-nombre');
  assert.equal(Tiendas.claveTienda(null), 'tienda-sin-nombre');
});

test('registrarTienda agrega la tienda una sola vez con su nombre e ícono', () => {
  const tiendas = { amazon: { nombre: 'Amazon', icono: 'package' } };

  assert.equal(Tiendas.registrarTienda(tiendas, 'Amazon'), 'amazon');
  assert.deepEqual(tiendas.amazon, { nombre: 'Amazon', icono: 'package' });

  assert.equal(Tiendas.registrarTienda(tiendas, 'Steam'), 'tienda-steam');
  assert.equal(Tiendas.registrarTienda(tiendas, 'Cyberpuerta'), 'tienda-cyberpuerta');
  assert.equal(Tiendas.registrarTienda(tiendas, 'Bodega Aurrera'), 'tienda-bodega-aurrera');
  assert.deepEqual(tiendas['tienda-steam'], { nombre: 'Steam', icono: 'tag' });
  assert.deepEqual(tiendas['tienda-cyberpuerta'], { nombre: 'Cyberpuerta', icono: 'tag' });
  assert.deepEqual(tiendas['tienda-bodega-aurrera'], { nombre: 'Bodega Aurrera', icono: 'cart' });

  // Volver a registrar no cambia el nombre ya guardado.
  Tiendas.registrarTienda(tiendas, 'STEAM');
  assert.equal(tiendas['tienda-steam'].nombre, 'Steam');
});

test('registrarTienda sin nombre usa «Tienda»', () => {
  const tiendas = {};
  assert.equal(Tiendas.registrarTienda(tiendas, '  '), 'tienda-sin-nombre');
  assert.deepEqual(tiendas['tienda-sin-nombre'], { nombre: 'Tienda', icono: 'tag' });
});

test('el feed y la API usan el mismo módulo, sin mapas propios', () => {
  const api = leer('js/api.js');
  const contexto = leer('js/app/contexto.js');
  assert.match(api, /CazaTiendas\.registrarTienda\(/);
  assert.match(contexto, /Tiendas\.registrarTienda\(/);
  assert.doesNotMatch(api, /function claveTienda/);
  // claveTiendaReal queda solo como atajo que delega en el módulo.
  assert.match(
    contexto,
    /function claveTiendaReal\(nombre\) \{\s*return Tiendas\.registrarTienda\(Datos\.TIENDAS, nombre\);\s*\}/,
  );
  assert.doesNotMatch(api + contexto, /'mercado libre':/);
});

test('el módulo de tiendas se carga antes que la API y la app', () => {
  const main = leer('js/main.mjs');
  const tiendas = main.indexOf("import './dominio/tiendas.js';");
  assert.ok(tiendas > -1, 'main.mjs importa dominio/tiendas.js');
  assert.ok(tiendas < main.indexOf("import './api.js';"));
  assert.ok(tiendas < main.indexOf("import './app/contexto.js';"));
});
