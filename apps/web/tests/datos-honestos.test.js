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
  // #109: el texto dice dónde se guardan y cuándo se revisan (solo con la
  // página abierta y con las ofertas de hoy), sin prometer avisos al celular.
  const html = leer('index.html');
  assert.doesNotMatch(textos, /enterarte cuando se alcance/);
  assert.match(html, /se guardan en este navegador y se revisan con las ofertas de hoy\s+solo mientras esta página está abierta/);
  assert.match(html, /avisos en tu celular usa la app Android/);
  assert.doesNotMatch(leer('js/app/ficha.js'), />Avisarme</);
  assert.match(leer('js/app/ficha.js'), /mientras esta página está abierta/);
  // El límite real (sin push con la app cerrada) queda documentado.
  assert.match(leer('js/notificaciones.js'), /avisos push reales con la app cerrada requieren/);
});

test('#109: la web no se presenta como comparador entre tiendas', () => {
  // Cada oferta real es de una sola tienda.
  const html = leer('index.html');
  const manifest = JSON.parse(leer('manifest.json'));
  for (const texto of [html, manifest.description, manifest.name]) {
    assert.doesNotMatch(texto, /Compara precios|Comparador de precios/i);
  }
  assert.match(html, /<title>Cazaofertas · Ofertas del día en México<\/title>/);
  assert.match(html, /Las mejores ofertas del día en México/);
  assert.match(manifest.description, /Las mejores ofertas del día en México/);
});

test('#109: el catálogo de ejemplo no se usa en las vistas', () => {
  for (const fuente of archivosApp()) {
    assert.doesNotMatch(fuente, /Datos\.PRODUCTOS/);
  }
  assert.doesNotMatch(leer('index.html'), /catálogo local/);
});

test('#109: textos consistentes (Guardados, Iniciar sesión, sin versión fija ni contacto inexistente)', () => {
  const textos = leer('index.html') + archivosApp().join('\n');
  assert.doesNotMatch(textos, /favoritos\.'|Quitar de favoritos|<h2>Favoritos<\/h2>/);
  assert.doesNotMatch(textos, /'Ingresa'|>Ingresa<|>Entrar</);
  assert.doesNotMatch(textos, /v1\.0/);
  assert.doesNotMatch(textos, /Limpiar filtros/);
  assert.match(leer('index.html'), />Limpiar búsqueda</);
  const legal = leer('legal.html');
  assert.doesNotMatch(legal, /contacta al responsable/);
  assert.doesNotMatch(legal, /desde el header/);
  assert.match(legal, /desde el encabezado/);
});

test('#46: el catálogo atribuye la fuente con enlace a Promodescuentos', () => {
  const html = leer('index.html');
  assert.match(html, /id="fuente-ofertas"[^]*href="https:\/\/www\.promodescuentos\.com\/"/);
  assert.match(leer('js/app/ficha.js'), /Fuente: Promodescuentos\./);
});

test('D-17: la página legal dice que la foto del reporte se sube a tu cuenta y solo tú la ves', () => {
  const legal = leer('legal.html');
  assert.doesNotMatch(legal, /\bStorage\b/);
  assert.match(legal, /foto opcional de un reporte se sube a tu cuenta/);
  assert.match(legal, /solo tú la ves/);
  assert.match(legal, /se borra con el reporte/);
  // Ya no puede decir que la foto se queda solo en el teléfono.
  assert.doesNotMatch(legal, /no se sube a ningún servidor/);
  assert.doesNotMatch(legal, /solo en tu teléfono/);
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
