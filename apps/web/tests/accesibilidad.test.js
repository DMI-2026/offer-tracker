// apps/web/tests/accesibilidad.test.js
// Patrón ARIA de pestañas con teclado y estado de los botones de alternar (#53).
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Navegacion = require('../js/navegacion.js');

function leer(relativo) {
  return fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
}

/** Lista de pestañas falsa: cada pestaña registra si recibió el foco. */
function crearLista(cantidad) {
  const enfocadas = [];
  const tabs = Array.from({ length: cantidad }, (_, i) => ({
    i,
    closest() {
      return this;
    },
    focus() {
      enfocadas.push(i);
    },
  }));
  let manejador = null;
  const lista = {
    querySelectorAll(selector) {
      assert.equal(selector, '[role="tab"]');
      return tabs;
    },
    addEventListener(tipo, fn) {
      assert.equal(tipo, 'keydown');
      manejador = fn;
    },
    removeEventListener(tipo, fn) {
      if (manejador === fn) manejador = null;
    },
  };
  function presionar(indice, tecla) {
    let prevenido = false;
    manejador({ key: tecla, target: tabs[indice], preventDefault: () => (prevenido = true) });
    return prevenido;
  }
  return { lista, enfocadas, presionar, activo: () => manejador !== null };
}

test('indiceTabDestino sigue el patrón ARIA: flechas circulares, Home y End', () => {
  assert.equal(Navegacion.indiceTabDestino(0, 4, 'ArrowRight'), 1);
  assert.equal(Navegacion.indiceTabDestino(3, 4, 'ArrowRight'), 0);
  assert.equal(Navegacion.indiceTabDestino(0, 4, 'ArrowLeft'), 3);
  assert.equal(Navegacion.indiceTabDestino(2, 4, 'ArrowLeft'), 1);
  assert.equal(Navegacion.indiceTabDestino(2, 4, 'Home'), 0);
  assert.equal(Navegacion.indiceTabDestino(1, 4, 'End'), 3);
  assert.equal(Navegacion.indiceTabDestino(1, 4, 'Enter'), -1);
  assert.equal(Navegacion.indiceTabDestino(1, 4, 'ArrowDown'), -1);
  assert.equal(Navegacion.indiceTabDestino(0, 0, 'ArrowRight'), -1);
});

test('las flechas mueven el foco entre pestañas y evitan el desplazamiento', () => {
  const { lista, enfocadas, presionar } = crearLista(4);
  Navegacion.crearTabsTeclado(lista);

  assert.equal(presionar(0, 'ArrowRight'), true);
  assert.equal(presionar(0, 'ArrowLeft'), true);
  assert.equal(presionar(2, 'End'), true);
  assert.equal(presionar(3, 'Home'), true);
  assert.deepEqual(enfocadas, [1, 3, 3, 0]);
});

test('otras teclas no mueven el foco ni se bloquean', () => {
  const { lista, enfocadas, presionar } = crearLista(4);
  Navegacion.crearTabsTeclado(lista);

  assert.equal(presionar(1, 'Enter'), false);
  assert.equal(presionar(1, 'Tab'), false);
  assert.deepEqual(enfocadas, []);
});

test('crearTabsTeclado devuelve una función que desinstala el manejador', () => {
  const caso = crearLista(2);
  const desinstalar = Navegacion.crearTabsTeclado(caso.lista);
  assert.equal(caso.activo(), true);
  desinstalar();
  assert.equal(caso.activo(), false);
});

test('la barra de pestañas instala la navegación con teclado', () => {
  assert.match(leer('js/app.js'), /Navegacion\.crearTabsTeclado\(\$\('#tabbar'\)\)/);
});

test('el corazón de la tarjeta expone su estado con aria-pressed y nombra el producto', () => {
  const tarjeta = leer('js/app/inicio.js');
  assert.match(tarjeta, /class="card-fav[^]*aria-pressed="' \+ \(fav \? 'true' : 'false'\)/);
  assert.match(tarjeta, /aria-label="Guardar ' \+ esc\(producto\.nombre\)/);

  const contexto = leer('js/app/contexto.js');
  assert.match(contexto, /nodo\.setAttribute\('aria-pressed', activo \? 'true' : 'false'\)/);
  assert.doesNotMatch(contexto, /Quitar de guardados/);
});

test('la tarjeta toma su nombre del contenido visible, sin aria-label que no coincida', () => {
  const tarjeta = leer('js/app/inicio.js');
  assert.doesNotMatch(tarjeta, /card-abrir[^>]*aria-label/);
  // La imagen es decorativa: el nombre ya está escrito al lado.
  assert.match(tarjeta, /Componentes\.crearImagen\(producto\.img, ''\)/);
});

test('crearImagen con alt vacío produce una imagen decorativa', () => {
  const Componentes = require('../js/componentes.js');
  assert.match(Componentes.crearImagen('https://x.test/a.jpg', ''), /alt=""/);
  const vacia = Componentes.crearImagen('', '');
  assert.match(vacia, /aria-hidden="true"/);
  assert.doesNotMatch(vacia, /role="img"/);
  // Sin alt explícito sigue siendo una imagen con nombre.
  assert.match(Componentes.crearImagen('', undefined), /role="img" aria-label="Producto"/);
  assert.match(Componentes.crearImagen('', 'Café'), /aria-label="Café"/);
});

test('los botones del encabezado tienen nombre aunque el texto se oculte en móvil', () => {
  const html = leer('index.html');
  assert.match(html, /id="btn-guardados" type="button" aria-labelledby="guardados-txt"/);
  assert.match(html, /<span class="accion-txt" id="guardados-txt">Guardados<\/span>/);
  assert.match(html, /id="btn-avatar" type="button" aria-labelledby="cuenta-txt"/);
});

test('el texto secundario cumple contraste AA (4.5:1) sobre los fondos claros', () => {
  const css = leer('css/base.css');
  const muted = css.match(/--muted:\s*(#[0-9a-fA-F]{6})/)[1];
  const lum = (hex) => {
    const [r, g, b] = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255)
      .map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const contraste = (a, b) => {
    const [x, y] = [lum(a), lum(b)].sort((m, n) => n - m);
    return (x + 0.05) / (y + 0.05);
  };
  // --papel, blanco de las tarjetas y --arena.
  for (const fondo of ['#FBFAF6', '#FFFFFF', '#F2EFE7']) {
    assert.ok(contraste(muted, fondo) >= 4.5, `${muted} sobre ${fondo}: ${contraste(muted, fondo).toFixed(2)}`);
  }
});

test('el riel de escritorio muestra la marca como enlace al inicio con nombre', () => {
  const html = leer('index.html');
  const marca = html.match(/<a class="marca-riel"[^>]*>([\s\S]*?)<\/a>/);
  assert.ok(marca, 'falta la marca del riel');
  assert.match(marca[0], /href="\.\/"/);
  assert.match(marca[0], /aria-label="Cazaofertas, inicio"/);
  // La imagen es decorativa: el nombre lo da el enlace.
  assert.match(marca[1], /<img src="assets\/icono\.svg" alt=""/);
});

test('cada ícono fijo de index.html existe en iconos.js', () => {
  const Iconos = require('../js/iconos.js');
  const nombres = [...leer('index.html').matchAll(/data-icono="([^"]+)"/g)].map((m) => m[1]);
  assert.ok(nombres.length >= 8);
  for (const nombre of nombres) assert.ok(Iconos.TRAZOS[nombre], `ícono desconocido: ${nombre}`);
});

test('el subtítulo usa la misma sangría que el título de la sección', () => {
  const css = leer('css/ajustes.css');
  // Valor horizontal del padding (el segundo en «arriba horizontal abajo»).
  const sangria = (regla) => css.match(new RegExp(`${regla} \{ padding: ([^;]+);`))[1].trim().split(/s+/)[1];
  assert.equal(sangria('\.hero-sub'), sangria('\.seccion-cab'));
});
