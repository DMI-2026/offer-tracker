// apps/web/tests/app-vistas.test.js
// #109: las vistas de la web (js/app/contexto, inicio, listas y ficha) en un
// contexto aislado con un DOM mínimo falso, los módulos de dominio reales y
// una red falsa. No se llama a ningún servicio real.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const leer = (relativo) => fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
const esperar = () => new Promise((resolve) => setImmediate(resolve));
const CLAVE_ALMACEN = 'cazaofertas.v1';

function crearElemento(nombre, documento) {
  const clases = new Set();
  const el = {
    nombre,
    _html: '',
    textContent: '',
    hidden: false,
    value: '',
    disabled: false,
    style: {},
    dataset: {},
    oyentes: {},
    atributos: {},
    offsetWidth: 0,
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
    focus() {},
  };
  return el;
}

function crearDocumento() {
  const elementos = new Map();
  const corazones = {};
  const documento = {
    elementos,
    corazones,
    querySelector(selector) {
      if (!elementos.has(selector)) elementos.set(selector, crearElemento(selector, documento));
      return elementos.get(selector);
    },
    querySelectorAll(selector) {
      return corazones[selector] || [];
    },
    createElement(tag) {
      return crearElemento(`<${tag}>`, documento);
    },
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
    precioCentavos: 100000,
    moneda: 'MXN',
    imagen: '',
    enlace: `https://www.promodescuentos.com/ofertas/oferta-${clave}`,
    categoria: 'Tecnología',
    fecha: '2026-12-06T10:00:00.000Z',
    ...extra,
  };
}

const respuestaJson = (datos, status = 200) => ({
  ok: status >= 200 && status < 300,
  status,
  json: async () => datos,
});

/**
 * Carga las vistas como en index.html. `red(url)` decide qué responde la red
 * (por defecto, un feed con `ofertas`); `almacen` es el localStorage inicial.
 */
function cargarVistas({
  ofertas = [oferta('123', 0)],
  red,
  historial = {},
  almacen = {},
  avisos = null,
  navegador = {},
} = {}) {
  const documento = crearDocumento();
  const pedidas = [];
  const observadores = [];
  const abiertas = [];
  const datosAlmacen = { ...almacen };
  const responder =
    red ||
    ((url) => {
      if (url.indexOf('historial') !== -1) return respuestaJson({ series: historial });
      return respuestaJson({ actualizadoEn: '2026-12-06T10:00:00.000Z', ofertas });
    });
  const contexto = {
    console,
    Date,
    Math,
    JSON,
    URL,
    Promise,
    performance: { now: () => 0 },
    document: documento,
    navigator: navegador,
    localStorage: {
      getItem: (k) => (k in datosAlmacen ? datosAlmacen[k] : null),
      setItem: (k, v) => (datosAlmacen[k] = String(v)),
      removeItem: (k) => delete datosAlmacen[k],
    },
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
    open: (...args) => abiertas.push(args),
    async fetch(url) {
      pedidas.push(url);
      return responder(url);
    },
    CazaComponentes: { crearImagen: () => '', engancharImagenes() {} },
    CazaIconos: { pintar() {} },
    CazaProducto: { crearTrampaFoco: () => ({ abrir() {}, cerrar() {} }) },
    CazaNavegacion: {},
    CazaAuth: null,
    CazaAvisos: avisos,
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
    // Cada archivo en su propio ámbito, como los módulos de main.mjs.
    vm.runInContext(`(function () {\n${leer(archivo)}\n}).call(globalThis);`, contexto, { filename: archivo });
  }
  const App = contexto.CazaApp;
  const $ = (selector) => documento.querySelector(selector);
  const tarjetas = () => ($('#grid-productos').innerHTML.match(/<article/g) || []).length;
  const verFinDeLista = () => {
    for (const observador of observadores) {
      if (observador.observados.length) observador.fn([{ isIntersecting: true }]);
    }
  };
  const guardado = () => JSON.parse(datosAlmacen[CLAVE_ALMACEN] || '{}');
  return { App, $, documento, pedidas, tarjetas, verFinDeLista, guardado, abiertas, contexto };
}

/** Arranque como app.js: pinta y luego carga las ofertas reales. */
async function arrancar(opciones) {
  const vistas = cargarVistas(opciones);
  vistas.App.renderTodo();
  vistas.App.renderInicio();
  await vistas.App.cargarOfertasReales();
  await esperar();
  return vistas;
}

describe('#109 punto 1: el scroll infinito no repite ofertas', () => {
  test('con 1 resultado pinta 1 tarjeta y oculta el indicador de más', async () => {
    const { tarjetas, verFinDeLista, $ } = await arrancar();
    assert.equal(tarjetas(), 1);
    verFinDeLista();
    verFinDeLista();
    assert.equal(tarjetas(), 1);
    assert.equal($('#fin-lista').style.display, 'none');
    assert.match($('#conteo-ofertas').textContent, /^1 oferta$/);
  });

  test('con 13 resultados pinta 12, luego 13 y se detiene', async () => {
    const ofertas = Array.from({ length: 13 }, (_, i) => oferta(String(500 + i), i));
    const { tarjetas, verFinDeLista, $ } = await arrancar({ ofertas });
    assert.equal(tarjetas(), 12);
    assert.notEqual($('#fin-lista').style.display, 'none');
    verFinDeLista();
    assert.equal(tarjetas(), 13);
    assert.equal($('#fin-lista').style.display, 'none');
    verFinDeLista();
    assert.equal(tarjetas(), 13);
    // Ninguna tarjeta repetida.
    const ids = [...$('#grid-productos').innerHTML.matchAll(/data-producto="([^"]+)"/g)].map((m) => m[1]);
    assert.equal(new Set(ids).size, 13);
    assert.match($('#conteo-ofertas').textContent, /^13 ofertas$/);
  });
});

describe('#109 punto 2: id estable para guardados y alertas', () => {
  test('el producto se identifica por la clave aunque cambie su posición en el feed', () => {
    const { App } = cargarVistas();
    const antes = App.ofertaRealAProducto(oferta('123', 0), 0);
    const despues = App.ofertaRealAProducto(oferta('123', 7), 7);
    assert.equal(antes.id, 'real-123');
    assert.equal(despues.id, antes.id);
  });

  test('los guardados con el formato viejo rN-clave se migran al cargar', () => {
    const viejo = {
      favoritos: ['real-r3-123', 'real-r1-123'],
      alertas: [{ id: 'a-1', productoId: 'real-r3-123', objetivo: 50000, activa: true }],
      snapshots: { 'real-r3-123': { id: 'real-r3-123', nombre: 'Viejo', ofertas: [] } },
    };
    const { App, guardado } = cargarVistas({ almacen: { [CLAVE_ALMACEN]: JSON.stringify(viejo) } });
    assert.deepEqual([...App.estado.favoritos], ['real-123']);
    assert.equal(App.estado.alertas[0].productoId, 'real-123');
    assert.deepEqual(Object.keys(App.estado.snapshots), ['real-123']);
    assert.equal(App.estado.snapshots['real-123'].id, 'real-123');
    assert.deepEqual(guardado().favoritos, ['real-123']);
  });

  test('una alerta detecta la baja real aunque la oferta cambie de posición', async () => {
    const mostrados = [];
    const avisos = {
      soportadas: () => true,
      permiso: () => 'granted',
      mostrar: async (titulo, cuerpo) => {
        mostrados.push(cuerpo);
        return true;
      },
    };
    // Se creó con el feed viejo (r3-123, $2,000) y hoy está en r9-123 a $900.
    const viejo = {
      favoritos: [],
      alertas: [{ id: 'a-1', productoId: 'real-r3-123', objetivo: 100000, activa: true, notificada: false }],
      snapshots: {
        'real-r3-123': {
          id: 'real-r3-123',
          nombre: 'Oferta 123',
          ofertas: [{ t: 'amazon', precio: 200000, envio: 0, hace: 0 }],
        },
      },
    };
    const { App } = await arrancar({
      ofertas: [oferta('123', 8, { precioCentavos: 90000 })],
      almacen: { [CLAVE_ALMACEN]: JSON.stringify(viejo) },
      avisos,
    });
    App.renderAlertas();
    await esperar();
    assert.equal(mostrados.length, 1);
    assert.match(mostrados[0], /\$900/);
    assert.equal(App.estado.alertas[0].notificada, true);
  });

  test('sin la oferta en el feed de hoy no avisa con el precio congelado', async () => {
    const mostrados = [];
    const avisos = {
      soportadas: () => true,
      permiso: () => 'granted',
      mostrar: async (t, cuerpo) => mostrados.push(cuerpo),
    };
    const viejo = {
      alertas: [{ id: 'a-1', productoId: 'real-999', objetivo: 300000, activa: true }],
      snapshots: {
        'real-999': { id: 'real-999', nombre: 'Ya no está', ofertas: [{ t: 'amazon', precio: 100, envio: 0, hace: 0 }] },
      },
    };
    const { App } = await arrancar({ almacen: { [CLAVE_ALMACEN]: JSON.stringify(viejo) }, avisos });
    App.renderAlertas();
    await esperar();
    assert.deepEqual(mostrados, []);
  });
});

describe('#109 punto 4: quitar un guardado no deja alertas huérfanas', () => {
  test('el snapshot se conserva si una alerta lo usa y la alerta sigue visible y borrable', async () => {
    const { App, $ } = await arrancar();
    const producto = App.productoPorId('real-123');
    App.alternarGuardado(producto);
    App.estado.alertas = [{ id: 'a-1', productoId: 'real-123', objetivo: 50000, activa: true }];
    App.alternarGuardado(producto);
    assert.ok(App.estado.snapshots['real-123'], 'la alerta conserva su snapshot');

    // Al día siguiente la oferta ya no está en el feed.
    App.runtime.productosReales = [];
    App.runtime.catalogoActivo = [];
    App.runtime.mapaVista = {};
    App.renderAlertas();
    assert.match($('#lista-alertas').innerHTML, /Oferta 123/);
    assert.match($('#lista-alertas').innerHTML, /data-alerta-borrar="a-1"/);

    // Sin snapshot (datos de una versión anterior) también se puede borrar.
    delete App.estado.snapshots['real-123'];
    App.renderAlertas();
    assert.match($('#lista-alertas').innerHTML, /data-alerta-borrar="a-1"/);
    $('#lista-alertas').oyentes.click({
      target: { closest: (s) => (s === '[data-alerta-borrar]' ? { dataset: { alertaBorrar: 'a-1' } } : null) },
    });
    assert.deepEqual([...App.estado.alertas], []);
  });
});

describe('#109 punto 5: sin catálogo de ejemplo al cargar', () => {
  test('mientras llega ofertas.json muestra «Cargando ofertas…» y ninguna tarjeta', () => {
    const { App, $, tarjetas } = cargarVistas();
    App.renderTodo();
    App.renderInicio();
    assert.equal(tarjetas(), 0);
    assert.equal($('#estado-feed').hidden, false);
    assert.match($('#estado-feed-texto').textContent, /Cargando ofertas…/);
    assert.equal($('#btn-reintentar').hidden, true);
    assert.equal($('#vacio-busqueda').hidden, true);
  });

  test('si falla muestra el error con «Reintentar», y reintentar carga las ofertas', async () => {
    let falla = true;
    const red = (url) => {
      if (falla) return respuestaJson({ error: 'Sin datos', codigo: 'SIN_DATOS' }, 503);
      if (url.indexOf('historial') !== -1) return respuestaJson({ series: {} });
      return respuestaJson({ ofertas: [oferta('123', 0)] });
    };
    const { App, $, tarjetas } = await arrancar({ red });
    assert.equal(tarjetas(), 0);
    assert.equal($('#estado-feed').hidden, false);
    assert.match($('#estado-feed-texto').textContent, /No pudimos cargar las ofertas/);
    assert.equal($('#btn-reintentar').hidden, false);
    assert.doesNotMatch($('#grid-productos').innerHTML, /Soundcore|Lenovo/);

    falla = false;
    await $('#btn-reintentar').oyentes.click();
    await esperar();
    assert.equal(tarjetas(), 1);
    assert.equal($('#estado-feed').hidden, true);
  });

  test('un guardado del catálogo de ejemplo de versiones anteriores se descarta', () => {
    const viejo = {
      favoritos: ['p01', 'real-123'],
      alertas: [{ id: 'a-1', productoId: 'p02', objetivo: 1, activa: true }],
      snapshots: { p01: { id: 'p01' }, 'real-123': { id: 'real-123' } },
    };
    const { App } = cargarVistas({ almacen: { [CLAVE_ALMACEN]: JSON.stringify(viejo) } });
    assert.deepEqual([...App.estado.favoritos], ['real-123']);
    assert.deepEqual([...App.estado.alertas], []);
    assert.deepEqual(Object.keys(App.estado.snapshots), ['real-123']);
  });
});

describe('#109 punto 6: búsqueda sin resultados', () => {
  test('explica que no hay resultados en las ofertas de hoy para lo buscado', async () => {
    const { App, $ } = await arrancar();
    App.estado.consulta = 'zzz <b>';
    await App.renderInicio();
    assert.equal($('#vacio-busqueda').hidden, false);
    assert.equal($('#vacio-busqueda-texto').textContent, 'Sin resultados en las ofertas de hoy para «zzz <b>».');
  });
});

describe('#109 punto 7: compartir incluye el enlace', () => {
  test('navigator.share recibe la URL https de la oferta', async () => {
    const compartidos = [];
    const navegador = { share: async (datos) => compartidos.push(datos) };
    const { App, $ } = await arrancar({ navegador });
    App.abrirFicha('real-123');
    $('#ficha-compartir').oyentes.click();
    assert.equal(compartidos.length, 1);
    assert.equal(compartidos[0].url, 'https://www.promodescuentos.com/ofertas/oferta-123');
  });

  test('sin share, lo copiado incluye el enlace', async () => {
    const copiados = [];
    const navegador = { clipboard: { writeText: async (t) => copiados.push(t) } };
    const { App, $ } = await arrancar({ navegador });
    App.abrirFicha('real-123');
    $('#ficha-compartir').oyentes.click();
    await esperar();
    assert.match(copiados[0], /https:\/\/www\.promodescuentos\.com\/ofertas\/oferta-123/);
  });
});

describe('#109 punto 9: historial de un solo día', () => {
  test('no promete que mañana aparecerá la línea', async () => {
    const hoy = new Date().toISOString().slice(0, 10);
    const { App } = await arrancar({ historial: { 123: [{ d: hoy, p: 100000 }] } });
    const bloque = App.bloqueHistorial(App.productoPorId('real-123'));
    assert.match(bloque, /Precio registrado hoy/);
    assert.doesNotMatch(bloque, /mañana/);
  });
});

describe('#109 punto 12: quitar desde Guardados vacía el corazón de la portada', () => {
  test('el corazón de la tarjeta deja de estar activo', async () => {
    const { App, $, documento } = await arrancar();
    App.alternarGuardado(App.productoPorId('real-123'));
    const corazon = documento.createElement('button');
    corazon.classList.add('activo');
    documento.corazones['[data-fav="real-123"]'] = [corazon];
    $('#lista-favoritos').oyentes.click({
      target: {
        closest: (s) => (s === '[data-quitar-fav]' ? { dataset: { quitarFav: 'real-123' } } : null),
      },
    });
    assert.deepEqual([...App.estado.favoritos], []);
    assert.equal(corazon.classList.contains('activo'), false);
    assert.equal(corazon.getAttribute('aria-pressed'), 'false');
  });
});

describe('#109 puntos 13 y 15: cuenta y textos', () => {
  test('sin sesión explica qué da la cuenta en la web', () => {
    const { App, $ } = cargarVistas();
    App.renderPerfil();
    const html = $('#perfil-contenido').innerHTML;
    assert.doesNotMatch(html, /Tu cuenta es real/);
    assert.match(html, /misma cuenta/);
    assert.match(html, /este navegador/);
    assert.match(html, />Iniciar sesión</);
  });

  test('con sesión no muestra la caja «Productos» ni una versión fija', () => {
    const { App, $ } = cargarVistas();
    App.estado.sesion = { correo: 'ana@example.com', nombre: 'Ana', verificado: true };
    App.renderPerfil();
    const html = $('#perfil-contenido').innerHTML;
    assert.doesNotMatch(html, /<span>Productos<\/span>/);
    assert.doesNotMatch(html, /v1\.0/);
  });

  test('plurales de guardados y alertas', async () => {
    const { App, $ } = await arrancar();
    App.alternarGuardado(App.productoPorId('real-123'));
    App.estado.alertas = [{ id: 'a-1', productoId: 'real-123', objetivo: 50000, activa: true }];
    App.renderTodo();
    assert.equal($('#conteo-favoritos').textContent, '1 guardado');
    assert.equal($('#conteo-alertas').textContent, '1 alerta');
    App.estado.alertas = [];
    App.renderTodo();
    assert.equal($('#conteo-alertas').textContent, '0 alertas');
  });

  test('sin sesión el encabezado dice «Iniciar sesión»', () => {
    const { App, $ } = cargarVistas();
    App.renderCuenta();
    assert.equal($('#cuenta-txt').textContent, 'Iniciar sesión');
  });
});
