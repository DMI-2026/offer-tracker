// apps/web/tests/regresiones.test.js
// Regresiones de errores que solo aparecían en el navegador (identificadores
// no declarados) y de la política de caché del service worker.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

function leer(relativo) {
  return fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
}

test('app.js usa App.intencion y no la variable I no declarada', () => {
  const fuente = leer('js/app.js');
  assert.doesNotMatch(fuente, /(^|[^.\w])I\./);
  assert.match(fuente, /App\.intencion\.pendiente/);
});

test('listas.js abre la ficha a través de App.abrirFicha', () => {
  const fuente = leer('js/app/listas.js');
  assert.match(fuente, /App\.abrirFicha\(/);
  assert.doesNotMatch(fuente, /(^|[^.\w])abrirFicha\(/);
});

test('el service worker excluye la API y peticiones autenticadas', () => {
  const fuente = leer('sw.js');
  assert.match(fuente, /startsWith\('\/api\/'\)/);
  assert.match(fuente, /headers\.has\('authorization'\)/);
});

test('el HTML carga un único módulo de entrada', () => {
  const html = leer('index.html');
  assert.match(html, /<script type="module" src="js\/main\.mjs"><\/script>/);
  assert.doesNotMatch(html, /<script src="js\//);
});
