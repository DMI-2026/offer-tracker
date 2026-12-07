// apps/web/tests/config.test.js
// La web publicada usa la API del servidor (D-11). Si la URL cambia y la CSP
// no, el navegador bloquea cada llamada y la web cae en silencio al JSON.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const WEB = path.join(__dirname, '..');
const leer = (ruta) => fs.readFileSync(path.join(WEB, ruta), 'utf8');

function configuracion() {
  const ventana = {};
  vm.runInNewContext(leer('js/config.js'), { window: ventana });
  return ventana;
}

function connectSrc(html) {
  const csp = html.match(/http-equiv="Content-Security-Policy" content="([^"]+)"/)[1];
  return csp
    .split(';')
    .map((d) => d.trim())
    .find((d) => d.startsWith('connect-src'))
    .split(/\s+/)
    .slice(1);
}

test('la web publicada apunta a la API por https y sin barra final', () => {
  const url = configuracion().CAZA_API_URL;
  assert.equal(url, 'https://cazaofertas.duckdns.org');
  assert.equal(new URL(url).origin, url);
});

test('la CSP de index.html permite conectarse a la API', () => {
  const origen = new URL(configuracion().CAZA_API_URL).origin;
  assert.ok(connectSrc(leer('index.html')).includes(origen), `connect-src sin ${origen}`);
});

test('el despliegue de Pages no quita la API de la CSP', () => {
  const flujo = fs.readFileSync(path.join(WEB, '../../.github/workflows/pages-dev.yml'), 'utf8');
  for (const [, patron] of flujo.matchAll(/sed -i 's#([^#]*)##' dist\/index\.html/g)) {
    assert.doesNotMatch('https://cazaofertas.duckdns.org', new RegExp(patron.trim()));
  }
});

test('el monitoreo de salud revisa la misma API que usa la web', () => {
  const flujo = fs.readFileSync(path.join(WEB, '../../.github/workflows/salud-api.yml'), 'utf8');
  const origen = new URL(configuracion().CAZA_API_URL).origin;
  assert.ok(flujo.includes(`${origen}/api/salud`), `salud-api.yml no revisa ${origen}/api/salud`);
  assert.match(flujo, /schedule:\s*\n\s*- cron:/, 'debe correr programado');
  assert.match(flujo, /permissions:\s*\n\s*contents: read/, 'solo lectura del repositorio');
});
