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

test('[hidden] oculta aunque la clase tenga display (#109)', () => {
  // .btn{display:inline-flex} anulaba el atributo hidden de «Activar avisos».
  const base = leer('css/base.css');
  assert.match(base, /\[hidden\]\s*\{\s*display:\s*none\s*!important;?\s*\}/);
  // El modal de acceso usa hidden + .abierto: al abrir debe quitar hidden.
  const acceso = leer('js/app/acceso.js');
  assert.match(acceso, /auth\.hidden = false;/);
  assert.match(acceso, /auth\.hidden = true;/);
});

test('el HTML carga un único módulo de entrada', () => {
  const html = leer('index.html');
  assert.match(html, /<script type="module" src="js\/main\.mjs"><\/script>/);
  assert.doesNotMatch(html, /<script src="js\//);
});

test('el sitio publicado no permite conexiones a localhost en la CSP (#54)', () => {
  const flujo = fs.readFileSync(path.join(__dirname, '..', '..', '..', '.github', 'workflows', 'pages-dev.yml'), 'utf8');
  assert.match(flujo, /sed -i 's# http:\/\/localhost:3300##' dist\/index\.html/);
  assert.match(flujo, /if grep -q 'localhost' dist\/index\.html; then/);
  // El mismo reemplazo del deploy deja la CSP sin localhost.
  const publicado = leer('index.html').replace(' http://localhost:3300', '');
  assert.doesNotMatch(publicado, /localhost/);
});

test('el script check de package.json revisa la sintaxis de todos los scripts (#52)', () => {
  const { scripts } = JSON.parse(leer('package.json'));
  const revisados = [...scripts.check.matchAll(/node --check (\S+)/g)].map((m) => m[1]);
  const todos = ['sw.js'];
  (function recorrer(dir) {
    for (const entrada of fs.readdirSync(path.join(__dirname, '..', dir), { withFileTypes: true })) {
      const relativo = `${dir}/${entrada.name}`;
      if (entrada.isDirectory()) recorrer(relativo);
      else if (/\.m?js$/.test(entrada.name)) todos.push(relativo);
    }
  })('js');
  assert.deepEqual(todos.filter((archivo) => !revisados.includes(archivo)), []);
});
