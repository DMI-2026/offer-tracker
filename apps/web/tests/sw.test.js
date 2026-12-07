// apps/web/tests/sw.test.js
// #52: el service worker se ejecuta en un contexto aislado con caché, red y
// self falsos. Se prueban el precache, la limpieza de versiones y cada
// estrategia de fetch, incluida la exclusión de la API y de peticiones con
// sesión.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const RAIZ = path.join(__dirname, '..');
const FUENTE = fs.readFileSync(path.join(RAIZ, 'sw.js'), 'utf8');
const ORIGEN = 'https://dmi-2026.github.io';

/** Respuesta mínima: ok según el estado y clone() para guardar en caché. */
function respuesta(cuerpo, status = 200) {
  return {
    cuerpo,
    status,
    ok: status >= 200 && status < 300,
    clone() {
      return respuesta(cuerpo, status);
    },
  };
}

function claveDe(peticion) {
  return typeof peticion === 'string' ? peticion : peticion.url;
}

/**
 * Carga sw.js con dobles. `red(url)` decide qué responde la red; si lanza,
 * simula estar sin conexión.
 */
function cargarSw({ red = () => respuesta('red'), cachesIniciales = {}, ventanas = [] } = {}) {
  const almacen = new Map(Object.entries(cachesIniciales).map(([n, c]) => [n, new Map(Object.entries(c))]));
  const pedidas = [];
  const oyentes = {};
  const eventos = [];
  const caches = {
    async open(nombre) {
      if (!almacen.has(nombre)) almacen.set(nombre, new Map());
      const mapa = almacen.get(nombre);
      return {
        async put(peticion, resp) {
          mapa.set(claveDe(peticion), resp);
        },
        async match(peticion) {
          return mapa.get(claveDe(peticion));
        },
      };
    },
    async keys() {
      return [...almacen.keys()];
    },
    async delete(nombre) {
      eventos.push(`delete:${nombre}`);
      return almacen.delete(nombre);
    },
  };
  const self = {
    location: { origin: ORIGEN },
    addEventListener(tipo, fn) {
      oyentes[tipo] = fn;
    },
    skipWaiting() {
      eventos.push('skipWaiting');
    },
    registration: { scope: `${ORIGEN}/offer-tracker/` },
    clients: {
      claim() {
        eventos.push('claim');
      },
      async matchAll(opciones) {
        eventos.push(`matchAll:${opciones && opciones.type}`);
        return ventanas;
      },
      async openWindow(url) {
        eventos.push(`openWindow:${url}`);
      },
    },
  };
  const contexto = {
    self,
    caches,
    URL,
    Response: { error: () => ({ tipo: 'error' }) },
    Promise,
    async fetch(peticion, opciones) {
      pedidas.push({ url: claveDe(peticion), opciones });
      return red(claveDe(peticion));
    },
  };
  vm.runInNewContext(`${FUENTE}\n;this.__SHELL = SHELL; this.__CACHE = CACHE;`, contexto);
  return {
    // Array.from: el arreglo del contexto aislado tiene otro prototipo.
    SHELL: Array.from(contexto.__SHELL),
    CACHE: contexto.__CACHE,
    almacen,
    pedidas,
    eventos,
    /** Dispara un evento con waitUntil y espera a que termine. */
    async ciclo(tipo, extra = {}) {
      let promesa;
      oyentes[tipo]({ ...extra, waitUntil: (p) => (promesa = p) });
      await promesa;
    },
    /** Dispara fetch; devuelve la respuesta o null si el SW no intervino. */
    async pedir({ url, method = 'GET', mode = 'cors', destination = '', autorizada = false }) {
      let respondida = null;
      oyentes.fetch({
        request: {
          url,
          method,
          mode,
          destination,
          headers: { has: (h) => autorizada && h === 'authorization' },
        },
        respondWith(p) {
          respondida = p;
        },
      });
      return respondida === null ? null : respondida;
    },
  };
}

describe('#52: service worker', () => {
  test('el precache incluye todo lo que carga la página', () => {
    const { SHELL } = cargarSw();
    const html = fs.readFileSync(path.join(RAIZ, 'index.html'), 'utf8');
    const main = fs.readFileSync(path.join(RAIZ, 'js/main.mjs'), 'utf8');
    const estilos = [...html.matchAll(/<link rel="stylesheet" href="([^"]+)"/g)].map((m) => m[1]);
    const modulos = [...main.matchAll(/^import '\.\/([^']+)';/gm)].map((m) => `js/${m[1]}`);
    assert.ok(modulos.length > 20, 'main.mjs debe importar los módulos');

    const faltan = ['index.html', 'js/main.mjs', ...estilos, ...modulos].filter((r) => !SHELL.includes(r));
    assert.deepEqual(faltan, []);
  });

  test('cada archivo del precache existe en el repositorio', () => {
    const { SHELL } = cargarSw();
    const inexistentes = SHELL.filter((r) => r !== './' && !fs.existsSync(path.join(RAIZ, r)));
    assert.deepEqual(inexistentes, []);
  });

  test('install guarda solo lo que respondió 200 y activa sin esperar', async () => {
    const sw = cargarSw({
      red: (url) => (url === 'legal.html' ? respuesta('', 404) : respuesta(`contenido:${url}`)),
    });

    await sw.ciclo('install');

    const guardado = sw.almacen.get(sw.CACHE);
    assert.equal(guardado.has('legal.html'), false);
    assert.equal(guardado.get('index.html').cuerpo, 'contenido:index.html');
    assert.equal(guardado.size, sw.SHELL.length - 1);
    assert.ok(sw.pedidas.every((p) => p.opciones && p.opciones.cache === 'reload'));
    assert.deepEqual(sw.eventos, ['skipWaiting']);
  });

  test('install tolera archivos que fallan por red', async () => {
    const sw = cargarSw({
      red: (url) => {
        if (url.startsWith('fonts/')) throw new TypeError('Failed to fetch');
        return respuesta('ok');
      },
    });

    await sw.ciclo('install');

    assert.equal(sw.almacen.get(sw.CACHE).has('fonts/outfit-latin.woff2'), false);
    assert.equal(sw.almacen.get(sw.CACHE).has('index.html'), true);
    assert.deepEqual(sw.eventos, ['skipWaiting']);
  });

  test('activate borra solo las cachés de otras versiones y toma control', async () => {
    const sw = cargarSw({
      cachesIniciales: { 'cazaofertas-viejo': {}, 'otra-app': {} },
    });
    await sw.ciclo('install');

    await sw.ciclo('activate');

    assert.deepEqual([...sw.almacen.keys()], [sw.CACHE]);
    assert.deepEqual(sw.eventos, ['skipWaiting', 'delete:cazaofertas-viejo', 'delete:otra-app', 'claim']);
  });

  for (const [caso, peticion] of [
    ['un POST', { url: `${ORIGEN}/datos/ofertas.json`, method: 'POST' }],
    ['otro origen', { url: 'https://images.weserv.nl/?url=x', destination: 'image' }],
    ['la API', { url: `${ORIGEN}/api/productos?q=tv` }],
    ['una petición con sesión', { url: `${ORIGEN}/datos/ofertas.json`, autorizada: true }],
  ]) {
    test(`no intercepta ${caso}`, async () => {
      const sw = cargarSw();
      assert.equal(await sw.pedir(peticion), null);
      assert.deepEqual(sw.pedidas, []);
    });
  }

  test('navegación sin red responde index.html desde la caché', async () => {
    const sw = cargarSw({
      red: () => {
        throw new TypeError('offline');
      },
      cachesIniciales: { 'cazaofertas-cazaofertas-v1': { 'index.html': respuesta('shell') } },
    });

    const resp = await sw.pedir({ url: `${ORIGEN}/offer-tracker/perfil`, mode: 'navigate' });

    assert.equal(resp.cuerpo, 'shell');
  });

  test('navegación sin red ni caché devuelve Response.error()', async () => {
    const sw = cargarSw({
      red: () => {
        throw new TypeError('offline');
      },
    });

    assert.deepEqual(await sw.pedir({ url: `${ORIGEN}/`, mode: 'navigate' }), { tipo: 'error' });
  });

  test('código: red primero y actualiza la caché; sin red usa la copia', async () => {
    let enLinea = true;
    const sw = cargarSw({
      red: () => {
        if (!enLinea) throw new TypeError('offline');
        return respuesta('app v2');
      },
    });
    const url = `${ORIGEN}/js/app.js`;

    assert.equal((await sw.pedir({ url, destination: 'script' })).cuerpo, 'app v2');
    enLinea = false;
    assert.equal((await sw.pedir({ url, destination: 'script' })).cuerpo, 'app v2');
    assert.equal(sw.pedidas.length, 2);
  });

  test('una respuesta de error no reemplaza la copia buena', async () => {
    const url = `${ORIGEN}/datos/ofertas.json`;
    const sw = cargarSw({
      red: () => respuesta('falla', 500),
      cachesIniciales: { 'cazaofertas-cazaofertas-v1': { [url]: respuesta('ofertas buenas') } },
    });

    const resp = await sw.pedir({ url });

    assert.equal(resp.status, 500);
    assert.equal(sw.almacen.get(sw.CACHE).get(url).cuerpo, 'ofertas buenas');
  });

  test('sin red ni copia, el error de red sube', async () => {
    const sw = cargarSw({
      red: () => {
        throw new TypeError('offline');
      },
    });

    await assert.rejects(sw.pedir({ url: `${ORIGEN}/js/nuevo.js`, destination: 'script' }), TypeError);
  });

  test('tipografías: caché primero, sin ir a la red si ya están', async () => {
    const url = `${ORIGEN}/fonts/outfit-latin.woff2`;
    const sw = cargarSw({
      cachesIniciales: { 'cazaofertas-cazaofertas-v1': { [url]: respuesta('fuente') } },
    });

    const resp = await sw.pedir({ url, destination: 'font' });

    assert.equal(resp.cuerpo, 'fuente');
    assert.deepEqual(sw.pedidas, []);
  });

  test('tipografías: si no están en caché se piden y se guardan', async () => {
    const url = `${ORIGEN}/fonts/dm-sans-latin.woff2`;
    const sw = cargarSw({ red: () => respuesta('fuente nueva') });

    await sw.pedir({ url, destination: 'font' });

    assert.equal(sw.almacen.get(sw.CACHE).get(url).cuerpo, 'fuente nueva');
  });
});

describe('#109: tocar un aviso de precio', () => {
  const notificacion = (eventos) => ({ notification: { close: () => eventos.push('close') } });

  test('enfoca la pestaña de la web si ya está abierta', async () => {
    const enfocadas = [];
    const ventanas = [
      { url: 'https://otro.example/', focus: async () => enfocadas.push('otro') },
      { url: `${ORIGEN}/offer-tracker/#alertas`, focus: async () => enfocadas.push('web') },
    ];
    const sw = cargarSw({ ventanas });
    await sw.ciclo('notificationclick', notificacion(sw.eventos));
    assert.deepEqual(enfocadas, ['web']);
    assert.deepEqual(sw.eventos, ['close', 'matchAll:window']);
  });

  test('si no hay pestaña abierta abre la web', async () => {
    const sw = cargarSw();
    await sw.ciclo('notificationclick', notificacion(sw.eventos));
    assert.deepEqual(sw.eventos, ['close', 'matchAll:window', `openWindow:${ORIGEN}/offer-tracker/`]);
  });
});
