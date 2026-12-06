// apps/web/tests/componentes.test.js
// #52: imágenes de producto (js/componentes.js) y trampa de foco de la ficha
// (js/producto.js) con elementos DOM falsos.
const { test, describe, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const Componentes = require('../js/componentes.js');
const Producto = require('../js/producto.js');

/** Elemento mínimo con dataset, classList, style, atributos y eventos. */
function elemento(props = {}) {
  const clases = new Set();
  const atributos = {};
  const oyentes = {};
  return {
    dataset: {},
    style: {},
    hijos: [],
    classList: { add: (c) => clases.add(c), contains: (c) => clases.has(c) },
    getAttribute: (n) => (n in atributos ? atributos[n] : null),
    setAttribute: (n, v) => (atributos[n] = String(v)),
    hasAttribute: (n) => n in atributos,
    addEventListener(tipo, fn, opciones) {
      oyentes[tipo] = { fn, opciones };
    },
    removeEventListener(tipo, fn) {
      if (oyentes[tipo] && oyentes[tipo].fn === fn) delete oyentes[tipo];
    },
    oyentes,
    ...props,
  };
}

afterEach(() => {
  delete globalThis.document;
  delete globalThis.getComputedStyle;
});

describe('#52: crearImagen', () => {
  test('escapa la URL y el texto alternativo para que no inyecten HTML', () => {
    const html = Componentes.crearImagen('https://x.test/a.jpg?a=1&b="2"', 'Café <b>"oferta"</b>');
    assert.equal(
      html,
      '<img src="https://x.test/a.jpg?a=1&amp;b=&quot;2&quot;" alt="Café &lt;b&gt;&quot;oferta&quot;&lt;/b&gt;" ' +
        'referrerpolicy="no-referrer" loading="lazy" decoding="async" class="img-producto" data-img="1">',
    );
  });

  test('acepta clase extra y carga inmediata', () => {
    const html = Componentes.crearImagen('https://x.test/a.jpg', 'A', { clase: 'grande', cargando: 'eager' });
    assert.match(html, / loading="eager" /);
    assert.match(html, / class="img-producto grande" /);
  });

  test('sin imagen con alt con comillas, el aria-label queda escapado', () => {
    assert.equal(
      Componentes.crearImagen('', 'Tele "4K"'),
      '<span class="img-vacia" role="img" aria-label="Tele &quot;4K&quot;" data-icono="tag"></span>',
    );
  });
});

describe('#52: respaldo de imágenes', () => {
  test('marcarError pone el fondo y una imagen transparente, una sola vez', () => {
    const img = elemento({ src: 'https://x.test/rota.jpg' });

    assert.equal(Componentes.marcarError(img), true);
    assert.equal(img.dataset.error, '1');
    assert.ok(img.classList.contains('img-respaldo'));
    assert.match(img.src, /^data:image\/gif;base64,/);
    assert.equal(img.style.objectFit, 'contain');
    assert.equal(Componentes.marcarError(img), false);
    assert.equal(Componentes.marcarError(null), false);
  });

  test('con DOM, agrega el ícono una vez y posiciona la caja', () => {
    const creados = [];
    globalThis.document = {
      createElement(tipo) {
        const el = elemento({ tipo });
        creados.push(el);
        return el;
      },
    };
    globalThis.getComputedStyle = () => ({ position: 'static' });
    let iconos = 0;
    const caja = elemento({
      querySelector: (sel) => (sel === '.img-respaldo-icono' && iconos ? {} : null),
      appendChild(hijo) {
        iconos++;
        this.hijos.push(hijo);
      },
    });

    Componentes.manejarError({ currentTarget: elemento({ parentElement: caja }) });
    Componentes.manejarError({ target: elemento({ parentElement: caja }) });

    assert.equal(caja.style.position, 'relative');
    assert.equal(caja.hijos.length, 1);
    assert.equal(caja.hijos[0].className, 'img-respaldo-icono');
    assert.equal(caja.hijos[0].getAttribute('aria-hidden'), 'true');
  });

  test('engancharImagenes enlaza error y load, y marca las que ya fallaron', () => {
    const cargada = elemento({ complete: true, naturalWidth: 300 });
    const rota = elemento({ complete: true, naturalWidth: 0 });
    const pendiente = elemento({ complete: false, naturalWidth: 0 });
    const contenedor = {
      querySelectorAll(selector) {
        assert.equal(selector, 'img:not([data-img-enlazada])');
        return [cargada, rota, pendiente];
      },
    };
    globalThis.document = contenedor;

    assert.equal(Componentes.engancharImagenes(contenedor), 3);

    assert.equal(cargada.dataset.cargada, '1');
    assert.equal(rota.dataset.error, '1');
    assert.equal(pendiente.dataset.cargada, undefined);
    assert.equal(pendiente.dataset.imgEnlazada, '1');
    assert.deepEqual(pendiente.oyentes.error.opciones, { once: true });
    pendiente.oyentes.load.fn();
    assert.equal(pendiente.dataset.cargada, '1');
  });

  test('sin DOM no hace nada', () => {
    assert.equal(Componentes.engancharImagenes(), 0);
    assert.equal(Componentes.asegurarCargaDiferida(), 0);
  });

  test('asegurarCargaDiferida solo completa los atributos que faltan', () => {
    const sinNada = elemento();
    const conLoading = elemento();
    conLoading.setAttribute('loading', 'eager');
    globalThis.document = { querySelectorAll: () => [sinNada, conLoading] };

    assert.equal(Componentes.asegurarCargaDiferida(), 3);

    assert.equal(sinNada.getAttribute('loading'), 'lazy');
    assert.equal(sinNada.getAttribute('decoding'), 'async');
    assert.equal(conLoading.getAttribute('loading'), 'eager');
  });
});

describe('#52: trampa de foco de la ficha', () => {
  /** Modal falso con botones enfocables y un document con activeElement. */
  function montar(cantidad = 3) {
    const doc = { activeElement: null };
    globalThis.document = doc;
    const enfocable = (nombre) =>
      elemento({
        nombre,
        offsetParent: {},
        isConnected: true,
        focus() {
          doc.activeElement = this;
        },
      });
    const botones = Array.from({ length: cantidad }, (_, i) => enfocable(`b${i}`));
    const contenedor = enfocable('modal');
    contenedor.querySelectorAll = () => botones;
    const origen = enfocable('tarjeta');
    origen.focus();
    function tab(shiftKey = false) {
      let prevenido = false;
      contenedor.oyentes.keydown.fn({ key: 'Tab', shiftKey, preventDefault: () => (prevenido = true) });
      return prevenido;
    }
    return { doc, botones, contenedor, origen, tab };
  }

  test('al abrir enfoca el botón de cerrar y marca el modal como enfocable', () => {
    const { doc, botones, contenedor } = montar();
    const trampa = Producto.crearTrampaFoco(contenedor, { botonCerrar: botones[1] });

    trampa.abrir();

    assert.equal(doc.activeElement, botones[1]);
    assert.equal(contenedor.getAttribute('tabindex'), '-1');
    assert.equal(trampa.estaActiva(), true);
  });

  test('Tab en el último vuelve al primero y Shift+Tab en el primero va al último', () => {
    const { doc, botones, contenedor, tab } = montar();
    Producto.crearTrampaFoco(contenedor).abrir();
    assert.equal(doc.activeElement, botones[0]);

    assert.equal(tab(true), true);
    assert.equal(doc.activeElement, botones[2]);
    assert.equal(tab(), true);
    assert.equal(doc.activeElement, botones[0]);
    // En medio, Tab sigue su curso normal.
    botones[1].focus();
    assert.equal(tab(), false);
  });

  test('sin enfocables el foco se queda en el modal', () => {
    const { doc, contenedor, tab } = montar(0);
    Producto.crearTrampaFoco(contenedor).abrir();

    assert.equal(tab(), true);
    assert.equal(doc.activeElement, contenedor);
  });

  test('al cerrar devuelve el foco a quien abrió la ficha y avisa', () => {
    const { doc, botones, contenedor, origen } = montar();
    let cerrada = 0;
    const trampa = Producto.crearTrampaFoco(contenedor, { alCerrar: () => cerrada++ });
    trampa.abrir();

    trampa.cerrar();
    trampa.cerrar();

    assert.equal(doc.activeElement, origen);
    assert.equal(cerrada, 1);
    assert.equal(trampa.estaActiva(), false);
    assert.equal(contenedor.oyentes.keydown, undefined);
    assert.notEqual(doc.activeElement, botones[0]);
  });

  test('enfocables omite los ocultos', () => {
    const { botones, contenedor } = montar();
    botones[1].offsetParent = null;

    assert.deepEqual(Producto.enfocables(contenedor).map((b) => b.nombre), ['b0', 'b2']);
    assert.deepEqual(Producto.enfocables(null), []);
  });
});
