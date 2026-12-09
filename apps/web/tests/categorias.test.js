// apps/web/tests/categorias.test.js
// #122: filtro por categoría en la pantalla de inicio. Primero la lógica pura
// (js/filtros.js) y luego la vista (js/app/inicio.js) en un contexto aislado
// con un DOM mínimo falso. No se llama a ningún servicio real.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { filtrar, categorias, categoriaDe } = require('../js/filtros.js');

const leer = (relativo) => fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
const esperar = () => new Promise((resolve) => setImmediate(resolve));

/* ---------- Lógica pura ---------- */

function producto(id, categoria, extra = {}) {
  return {
    id,
    nombre: `Producto ${id}`,
    marca: 'Marca',
    categoria,
    ofertas: [{ t: 'amazon', precio: 100000, envio: 0 }],
    ...extra,
  };
}

describe('#122 categorias: conteos y orden', () => {
  test('cuenta por categoría y ordena por cantidad descendente', () => {
    const lista = [
      producto('1', 'Hogar'),
      producto('2', 'Videojuegos'),
      producto('3', 'Videojuegos'),
      producto('4', 'Videojuegos'),
      producto('5', 'Tecnología'),
      producto('6', 'Tecnología'),
    ];
    assert.deepEqual(categorias(lista), [
      { nombre: 'Videojuegos', cantidad: 3 },
      { nombre: 'Tecnología', cantidad: 2 },
      { nombre: 'Hogar', cantidad: 1 },
    ]);
  });

  test('con la misma cantidad desempata por nombre, sin importar acentos', () => {
    const lista = [producto('1', 'Salud'), producto('2', 'Ágora'), producto('3', 'Familia')];
    assert.deepEqual(
      categorias(lista).map((c) => c.nombre),
      ['Ágora', 'Familia', 'Salud'],
    );
  });

  test('categoría vacía, solo espacios o ausente cuenta como «Otros»', () => {
    const lista = [
      producto('1', ''),
      producto('2', '   '),
      producto('3', undefined),
      producto('4', null),
      producto('5', 42),
      producto('6', 'Otros'),
      producto('7', 'Hogar'),
    ];
    assert.deepEqual(categorias(lista), [
      { nombre: 'Otros', cantidad: 6 },
      { nombre: 'Hogar', cantidad: 1 },
    ]);
  });

  test('recorta espacios al agrupar y una lista vacía no tiene categorías', () => {
    assert.deepEqual(categorias([producto('1', ' Hogar '), producto('2', 'Hogar')]), [
      { nombre: 'Hogar', cantidad: 2 },
    ]);
    assert.deepEqual(categorias([]), []);
    assert.deepEqual(categorias(null), []);
  });

  test('categoriaDe devuelve la categoría o «Otros»', () => {
    assert.equal(categoriaDe(producto('1', 'Hogar')), 'Hogar');
    assert.equal(categoriaDe(producto('1', '')), 'Otros');
    assert.equal(categoriaDe({}), 'Otros');
  });

  test('un nombre como «constructor» no rompe el conteo', () => {
    const lista = [producto('1', 'constructor'), producto('2', '__proto__'), producto('3', 'constructor')];
    assert.deepEqual(categorias(lista), [
      { nombre: 'constructor', cantidad: 2 },
      { nombre: '__proto__', cantidad: 1 },
    ]);
  });
});

describe('#122 filtrar: categoría + texto + tienda', () => {
  const lista = [
    producto('1', 'Videojuegos', { nombre: 'Control Xbox', ofertas: [{ t: 'amazon', precio: 1, envio: 0 }] }),
    producto('2', 'Videojuegos', { nombre: 'Control PlayStation', ofertas: [{ t: 'liverpool', precio: 1, envio: 0 }] }),
    producto('3', 'Hogar', { nombre: 'Control de temperatura', ofertas: [{ t: 'amazon', precio: 1, envio: 0 }] }),
    producto('4', '', { nombre: 'Control remoto', ofertas: [{ t: 'amazon', precio: 1, envio: 0 }] }),
  ];
  const ids = (r) => r.map((p) => p.id).sort();

  test('solo categoría', () => {
    assert.deepEqual(ids(filtrar(lista, { categoria: 'Videojuegos' })), ['1', '2']);
  });

  test('categoría + texto', () => {
    assert.deepEqual(ids(filtrar(lista, { categoria: 'Videojuegos', consulta: 'xbox' })), ['1']);
    assert.deepEqual(ids(filtrar(lista, { categoria: 'Hogar', consulta: 'xbox' })), []);
  });

  test('categoría + texto + tienda', () => {
    assert.deepEqual(
      ids(filtrar(lista, { categoria: 'Videojuegos', consulta: 'control', tiendas: ['liverpool'] })),
      ['2'],
    );
    assert.deepEqual(
      ids(filtrar(lista, { categoria: 'Videojuegos', consulta: 'control', tiendas: ['amazon'] })),
      ['1'],
    );
  });

  test('«Todas» o sin categoría no filtra y deja texto y tienda', () => {
    assert.deepEqual(ids(filtrar(lista, { categoria: 'Todas', consulta: 'control' })), ['1', '2', '3', '4']);
    assert.deepEqual(ids(filtrar(lista, { consulta: 'control', tiendas: ['amazon'] })), ['1', '3', '4']);
  });

  test('«Otros» trae los productos sin categoría', () => {
    assert.deepEqual(ids(filtrar(lista, { categoria: 'Otros' })), ['4']);
  });

  test('una categoría que no existe no devuelve nada', () => {
    assert.deepEqual(filtrar(lista, { categoria: 'Inexistente' }), []);
  });
});

/* ---------- Vista de inicio ---------- */

function crearElemento(nombre, documento) {
  const clases = new Set();
  return {
    nombre,
    _html: '',
    textContent: '',
    hidden: false,
    value: '',
    scrollLeft: 0,
    style: {},
    dataset: {},
    oyentes: {},
    atributos: {},
    offsetWidth: 0,
    enfocado: false,
    classList: {
      add: (c) => clases.add(c),
      remove: (c) => clases.delete(c),
      contains: (c) => clases.has(c),
      toggle(c, forzar) {
        const activo = forzar === undefined ? !clases.has(c) : !!forzar;
        if (activo) clases.add(c);
        else clases.delete(c);
        return activo;
      },
    },
    get innerHTML() {
      return this._html;
    },
    set innerHTML(valor) {
      this._html = String(valor);
    },
    insertAdjacentHTML(_posicion, html) {
      this._html += html;
    },
    get children() {
      return (this._html.match(/<article/g) || []).map(() => ({}));
    },
    addEventListener(tipo, fn) {
      this.oyentes[tipo] = fn;
    },
    querySelector(selector) {
      return documento.querySelector(`${nombre} ${selector}`);
    },
    querySelectorAll() {
      return [];
    },
    setAttribute(k, v) {
      this.atributos[k] = String(v);
    },
    getAttribute(k) {
      return this.atributos[k];
    },
    appendChild() {},
    remove() {},
    focus() {
      this.enfocado = true;
    },
  };
}

function crearDocumento() {
  const elementos = new Map();
  const documento = {
    querySelector(selector) {
      if (!elementos.has(selector)) elementos.set(selector, crearElemento(selector, documento));
      return elementos.get(selector);
    },
    querySelectorAll: () => [],
    createElement: (tag) => crearElemento(`<${tag}>`, documento),
  };
  documento.body = crearElemento('body', documento);
  return documento;
}

function oferta(clave, indice, extra = {}) {
  return {
    id: `r${indice + 1}-${clave}`,
    clave,
    titulo: `Oferta ${clave}`,
    tienda: 'Amazon',
    precioCentavos: 100000 + indice,
    moneda: 'MXN',
    imagen: '',
    enlace: `https://www.promodescuentos.com/ofertas/oferta-${clave}`,
    categoria: 'Tecnología',
    fecha: '2026-12-06T10:00:00.000Z',
    ...extra,
  };
}

function cargarVistas(ofertas) {
  const documento = crearDocumento();
  const observadores = [];
  const contexto = {
    console,
    Date,
    Math,
    JSON,
    URL,
    Promise,
    performance: { now: () => 0 },
    document: documento,
    navigator: {},
    localStorage: { getItem: () => null, setItem() {}, removeItem() {} },
    location: { href: 'https://dmi-2026.github.io/offer-tracker/' },
    setTimeout: (fn) => {
      fn();
      return 1;
    },
    clearTimeout() {},
    requestAnimationFrame: (fn) => fn(10000),
    IntersectionObserver: class {
      constructor(fn) {
        this.fn = fn;
        this.observados = [];
        observadores.push(this);
      }
      observe(el) {
        this.observados.push(el);
      }
      disconnect() {
        this.observados = [];
      }
    },
    async fetch(url) {
      const cuerpo = url.indexOf('historial') !== -1
        ? { series: {} }
        : { actualizadoEn: '2026-12-06T10:00:00.000Z', ofertas };
      return { ok: true, status: 200, json: async () => cuerpo };
    },
    CazaComponentes: { crearImagen: () => '', engancharImagenes() {} },
    CazaIconos: { pintar() {} },
    CazaProducto: { crearTrampaFoco: () => ({ abrir() {}, cerrar() {} }) },
    CazaNavegacion: {},
    CazaAuth: null,
    CazaAvisos: null,
  };
  contexto.window = contexto;
  contexto.globalThis = contexto;
  vm.createContext(contexto);
  for (const archivo of [
    'js/dominio/validacion.js',
    'js/dominio/tiendas.js',
    'js/datos.js',
    'js/util.js',
    'js/ofertas.js',
    'js/estado.js',
    'js/filtros.js',
    'js/cuentas.js',
    'js/app/contexto.js',
    'js/app/inicio.js',
    'js/app/listas.js',
    'js/app/ficha.js',
  ]) {
    vm.runInContext(`(function () {\n${leer(archivo)}\n}).call(globalThis);`, contexto, { filename: archivo });
  }
  const App = contexto.CazaApp;
  const $ = (selector) => documento.querySelector(selector);
  const tarjetas = () => ($('#grid-productos').innerHTML.match(/<article/g) || []).length;
  const verFinDeLista = () => {
    for (const o of observadores) if (o.observados.length) o.fn([{ isIntersecting: true }]);
  };
  /** Toca un chip como lo haría el navegador (delegación en el contenedor). */
  const tocarChip = (categoria) => {
    const boton = { dataset: { categoria }, closest: () => boton };
    $('#chips-categoria').oyentes.click({ target: boton });
  };
  const chips = () =>
    [...$('#chips-categoria').innerHTML.matchAll(/<button[^>]*>/g)].map((m) => m[0]);
  return { App, $, tarjetas, verFinDeLista, tocarChip, chips };
}

async function arrancar(ofertas) {
  const vistas = cargarVistas(ofertas);
  vistas.App.renderTodo();
  vistas.App.renderInicio();
  await vistas.App.cargarOfertasReales();
  await esperar();
  return vistas;
}

/** 30 de Tecnología, 5 de Hogar, 2 sin categoría (→ «Otros»). */
function feedMixto() {
  const lista = [];
  for (let i = 0; i < 30; i++) lista.push(oferta(`t${i}`, lista.length, { categoria: 'Tecnología' }));
  for (let i = 0; i < 5; i++) lista.push(oferta(`h${i}`, lista.length, { categoria: 'Hogar' }));
  lista.push(oferta('o1', lista.length, { categoria: '' }));
  lista.push(oferta('o2', lista.length, { categoria: undefined }));
  return lista;
}

describe('#122 chips de categoría en el inicio', () => {
  test('«Todas» primero y luego las categorías por cantidad, con conteo accesible', async () => {
    const { chips } = await arrancar(feedMixto());
    const botones = chips();
    assert.equal(botones.length, 4);
    assert.match(botones[0], /data-categoria="Todas"/);
    assert.match(botones[0], /aria-pressed="true"/);
    assert.match(botones[0], /aria-label="Todas, 37 ofertas"/);
    assert.match(botones[1], /data-categoria="Tecnología"/);
    assert.match(botones[1], /aria-label="Tecnología, 30 ofertas"/);
    assert.match(botones[2], /data-categoria="Hogar"/);
    assert.match(botones[3], /data-categoria="Otros"/);
    assert.match(botones[3], /aria-label="Otros, 2 ofertas"/);
    for (const boton of botones.slice(1)) assert.match(boton, /aria-pressed="false"/);
    for (const boton of botones) assert.match(boton, /type="button"/);
  });

  test('el nombre de la categoría se escapa y no inyecta HTML', async () => {
    const mala = '<img src=x onerror=alert(1)>"&';
    const { $ } = await arrancar([oferta('a', 0, { categoria: mala })]);
    const html = $('#chips-categoria').innerHTML;
    assert.ok(!html.includes('<img'), html);
    assert.match(html, /&lt;img src=x onerror=alert\(1\)&gt;&quot;&amp;/);
  });

  test('mientras carga o si no hay ofertas, la fila de chips se oculta', async () => {
    const { $, App } = cargarVistas([]);
    App.renderInicio(); // estado «cargando»
    assert.equal($('#chips-categoria').hidden, true);
    const vacio = await arrancar([]);
    assert.equal(vacio.$('#chips-categoria').hidden, true);
    const conOfertas = await arrancar([oferta('a', 0)]);
    assert.equal(conOfertas.$('#chips-categoria').hidden, false);
  });

  test('elegir una categoría filtra, marca el chip y refleja el conteo en la cabecera', async () => {
    const { $, tarjetas, tocarChip, chips, App } = await arrancar(feedMixto());
    tocarChip('Hogar');
    assert.equal(App.estado.categoria, 'Hogar');
    assert.equal(tarjetas(), 5);
    assert.equal(App.runtime.listaBase.length, 5);
    assert.match($('#conteo-ofertas').textContent, /^5 de 37 ofertas$/);
    const botones = chips();
    assert.match(botones.find((b) => /data-categoria="Hogar"/.test(b)), /aria-pressed="true"/);
    assert.match(botones.find((b) => /data-categoria="Todas"/.test(b)), /aria-pressed="false"/);
    assert.match(botones.find((b) => /data-categoria="Tecnología"/.test(b)), /aria-pressed="false"/);
  });

  test('«Otros» muestra las ofertas sin categoría', async () => {
    const { tarjetas, tocarChip } = await arrancar(feedMixto());
    tocarChip('Otros');
    assert.equal(tarjetas(), 2);
  });

  test('cambiar de categoría reinicia la paginación', async () => {
    const { tarjetas, verFinDeLista, tocarChip, App } = await arrancar(feedMixto());
    assert.equal(tarjetas(), 12);
    verFinDeLista();
    verFinDeLista();
    assert.equal(tarjetas(), 36);
    tocarChip('Tecnología');
    assert.equal(App.runtime.paginaCargada, 1);
    assert.equal(tarjetas(), 12);
    verFinDeLista();
    assert.equal(tarjetas(), 24);
    verFinDeLista();
    assert.equal(tarjetas(), 30);
    tocarChip('Todas');
    assert.equal(tarjetas(), 12);
  });

  test('combina con la búsqueda y «Todas» limpia solo la categoría', async () => {
    const { $, tarjetas, tocarChip, App } = await arrancar(feedMixto());
    App.estado.consulta = 't1';
    App.renderInicio();
    // «t1», «t10»…«t19» de Tecnología.
    assert.equal(tarjetas(), 11);
    tocarChip('Tecnología');
    assert.equal(tarjetas(), 11);
    assert.match($('#conteo-ofertas').textContent, /^11 de 37 ofertas$/);
    tocarChip('Hogar');
    assert.equal(tarjetas(), 0);
    tocarChip('Todas');
    assert.equal(App.estado.categoria, 'Todas');
    assert.equal(App.estado.consulta, 't1');
    assert.equal(tarjetas(), 11);
  });

  test('respeta el filtro por tienda del estado', async () => {
    const lista = [
      oferta('a', 0, { categoria: 'Hogar', tienda: 'Amazon' }),
      oferta('b', 1, { categoria: 'Hogar', tienda: 'Liverpool' }),
    ];
    const { tarjetas, tocarChip, App } = await arrancar(lista);
    App.estado.tiendas = [App.claveTiendaReal('Liverpool')];
    tocarChip('Hogar');
    assert.equal(tarjetas(), 1);
  });

  test('sin resultados de categoría + búsqueda: mensaje coherente y «Quitar filtros»', async () => {
    const { $, tarjetas, tocarChip, App } = await arrancar(feedMixto());
    App.estado.consulta = 'zzz';
    tocarChip('Hogar');
    assert.equal(tarjetas(), 0);
    assert.equal($('#vacio-busqueda').hidden, false);
    assert.equal($('#vacio-busqueda-texto').textContent, 'Sin resultados para «zzz» en la categoría «Hogar».');
    assert.equal($('#btn-limpiar-busqueda').hidden, false);
    assert.equal($('#btn-limpiar-busqueda').textContent, 'Quitar filtros');
    assert.match($('#conteo-ofertas').textContent, /^0 de 37 ofertas$/);
    // «Quitar filtros» deja la lista completa.
    $('#btn-limpiar-busqueda').oyentes.click();
    assert.equal(App.estado.consulta, '');
    assert.equal(App.estado.categoria, 'Todas');
    assert.equal(tarjetas(), 12);
    assert.equal($('#vacio-busqueda').hidden, true);
  });

  test('sin resultados solo por búsqueda conserva el mensaje de siempre', async () => {
    const { $, App } = await arrancar(feedMixto());
    App.estado.consulta = 'zzz';
    App.renderInicio();
    assert.equal($('#vacio-busqueda-texto').textContent, 'Sin resultados en las ofertas de hoy para «zzz».');
    assert.equal($('#btn-limpiar-busqueda').textContent, 'Limpiar búsqueda');
  });

  test('un valor que no es una categoría cargada se ignora', async () => {
    const { tarjetas, tocarChip, App } = await arrancar(feedMixto());
    tocarChip('Inexistente');
    assert.equal(App.estado.categoria, 'Todas');
    assert.equal(tarjetas(), 12);
  });

  test('si la categoría elegida desaparece del feed vuelve a «Todas»', async () => {
    const { tarjetas, tocarChip, App } = await arrancar(feedMixto());
    tocarChip('Hogar');
    App.runtime.productosReales = App.runtime.productosReales.filter((p) => p.categoria !== 'Hogar');
    App.renderInicio();
    assert.equal(App.estado.categoria, 'Todas');
    assert.equal(tarjetas(), 12);
  });

  test('conserva el desplazamiento de la fila y el foco en el chip elegido', async () => {
    const { $, tocarChip } = await arrancar(feedMixto());
    const caja = $('#chips-categoria');
    caja.scrollLeft = 120;
    tocarChip('Hogar');
    assert.equal(caja.scrollLeft, 120);
    assert.equal(caja.querySelector('[aria-pressed="true"]').enfocado, true);
  });
});

describe('#122 index.html y estilos', () => {
  test('la portada tiene el contenedor de chips accesible antes de la cuadrícula', () => {
    const html = leer('index.html');
    const caja = html.indexOf('id="chips-categoria"');
    assert.ok(caja > 0);
    assert.ok(caja < html.indexOf('id="grid-productos"'));
    assert.match(html, /id="chips-categoria"[^>]*role="group"[^>]*aria-label="Filtrar por categoría"/);
  });

  test('los chips se desplazan en horizontal sin ensanchar la página y con foco visible', () => {
    const css = leer('css/componentes.css');
    const bloque = css.match(/\.chips-categoria\s*\{[^}]*\}/);
    assert.ok(bloque, 'falta .chips-categoria');
    assert.match(bloque[0], /overflow-x:\s*auto/);
    assert.match(bloque[0], /-webkit-overflow-scrolling:\s*touch/);
    assert.match(css, /\.chip-categoria\[aria-pressed="true"\]/);
    assert.match(css, /\.chip-categoria\s*\{[^}]*flex:\s*0 0 auto/);
  });
});
