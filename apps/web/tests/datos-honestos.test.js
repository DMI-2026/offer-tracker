// apps/web/tests/datos-honestos.test.js
// La web no presenta como reales datos que no lo son (#44) y atribuye la
// fuente de las ofertas y el proxy de imágenes (#46).
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Estado = require('../js/estado.js');

function leer(relativo) {
  return fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
}

function archivosApp() {
  const carpeta = path.join(__dirname, '..', 'js', 'app');
  return fs.readdirSync(carpeta).map((nombre) => leer(path.join('js', 'app', nombre)));
}

test('#44: una oferta real (una sola tienda) no muestra porcentaje de baja', () => {
  const real = {
    id: 'real-r1-123',
    enlace: 'https://www.promodescuentos.com/ofertas/x-123',
    ofertas: [{ t: 'amazon', precio: 129900, envio: 0, sinEnvio: true, hace: 5 }],
  };
  assert.equal(Estado.ahorroPct(real), 0);
});

test('#44: ninguna pantalla usa la curva de historial simulada', () => {
  for (const fuente of archivosApp()) {
    assert.doesNotMatch(fuente, /Estado\.historial\(/);
  }
  // La ficha solo grafica la serie real de historial.json.
  const contexto = leer('js/app/contexto.js');
  assert.match(contexto, /var serie = Array\.isArray\(R\.historialReal\[clave\]\)/);
});

test('#44: las ofertas del feed y de la API no afirman «envío gratis»', () => {
  // Sin dato de envío se marcan sinEnvio y la ficha no muestra nada.
  const contexto = leer('js/app/contexto.js');
  const api = leer('js/api.js');
  assert.match(contexto, /sinEnvio: true/);
  assert.match(api, /sinEnvio: true/);
  const ficha = leer('js/app/ficha.js');
  assert.match(ficha, /var envio = oferta\.sinEnvio\s*\?\s*''/);
});

test('#44: los textos de avisos describen lo que hace la web', () => {
  const textos = leer('index.html') + archivosApp().join('\n');
  assert.doesNotMatch(textos, /segundo exacto/i);
  assert.doesNotMatch(textos, /te avisamos en el/i);
  assert.match(leer('index.html'), /Activa los avisos del navegador para enterarte cuando se alcance tu precio objetivo\./);
  // El límite real (sin push con la app cerrada) queda documentado.
  assert.match(leer('js/notificaciones.js'), /avisos push reales con la app cerrada requieren/);
});

test('#46: el catálogo atribuye la fuente con enlace a Promodescuentos', () => {
  const html = leer('index.html');
  assert.match(html, /id="fuente-ofertas"[^]*href="https:\/\/www\.promodescuentos\.com\/"/);
  assert.match(leer('js/app/ficha.js'), /Fuente: Promodescuentos\./);
});

test('D-13: la página legal no promete fotos de reportes ni Storage', () => {
  const legal = leer('legal.html');
  assert.doesNotMatch(legal, /\bStorage\b/);
  assert.doesNotMatch(legal, /fotos de reportes/i);
  assert.match(legal, /reportes no llevan fotos/);
});

test('#46: la página legal nombra el proxy de imágenes que recibe la petición', () => {
  const legal = leer('legal.html');
  assert.match(legal, /images\.weserv\.nl/);
  assert.match(legal, /tercer/i);
});

test('#46: el cron se identifica como el proyecto, no como un navegador', () => {
  const script = fs.readFileSync(path.join(__dirname, '..', '..', '..', 'scripts', 'actualizar-ofertas.mjs'), 'utf8');
  assert.match(script, /const UA = 'Cazaofertas\/1\.0 \(\+https:\/\/github\.com\/DMI-2026\/offer-tracker\)'/);
  assert.doesNotMatch(script, /Mozilla\/5\.0/);
});
