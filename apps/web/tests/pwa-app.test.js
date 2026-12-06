// apps/web/tests/pwa-app.test.js
// #52: registro del service worker (js/pwa.js) y enlaces de la barra y el
// encabezado (js/app.js), ejecutados en un contexto aislado con un navegador
// y una CazaApp falsos.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const leer = (relativo) => fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
const esperarMicrotareas = () => new Promise((resolve) => setImmediate(resolve));

/** Carga pwa.js con un navegador falso configurable. */
function cargarPwa({
  soporta = true,
  seguro = true,
  listo = true,
  registro = 'ok',
  controlador = true,
  yaRecargo = false,
  sinStorage = false,
} = {}) {
  const log = [];
  const oyentesVentana = {};
  const oyentesRegistro = {};
  const nuevo = { state: 'installing', oyentes: {} };
  nuevo.addEventListener = (tipo, fn) => (nuevo.oyentes[tipo] = fn);
  const almacen = yaRecargo ? { 'caza-recarga': '1' } : {};
  const contexto = {
    console: { info: (m) => log.push(`info:${m}`), warn: (m) => log.push(`warn:${m}`) },
    document: { readyState: listo ? 'complete' : 'loading' },
    window: {
      isSecureContext: seguro,
      location: { reload: () => log.push('reload') },
      addEventListener: (tipo, fn) => (oyentesVentana[tipo] = fn),
    },
    sessionStorage: {
      getItem(k) {
        if (sinStorage) throw new Error('SecurityError');
        return almacen[k] || null;
      },
      setItem(k, v) {
        almacen[k] = v;
      },
    },
    navigator: soporta
      ? {
          serviceWorker: {
            controller: controlador ? {} : null,
            register(ruta) {
              log.push(`register:${ruta}`);
              if (registro === 'falla') return Promise.reject(new Error('bloqueado'));
              return Promise.resolve({
                installing: nuevo,
                addEventListener: (tipo, fn) => (oyentesRegistro[tipo] = fn),
              });
            },
          },
        }
      : {},
  };
  vm.runInNewContext(leer('js/pwa.js'), contexto);
  return { log, oyentesVentana, oyentesRegistro, nuevo, almacen };
}

describe('#52: registro del service worker', () => {
  test('con la página cargada y contexto seguro registra sw.js', async () => {
    const { log } = cargarPwa();
    await esperarMicrotareas();
    assert.deepEqual(log, ['register:sw.js']);
  });

  test('si la página aún carga, espera al evento load', async () => {
    const { log, oyentesVentana } = cargarPwa({ listo: false });
    assert.deepEqual(log, []);
    oyentesVentana.load();
    await esperarMicrotareas();
    assert.deepEqual(log, ['register:sw.js']);
  });

  test('sin soporte o sin HTTPS no registra y la app sigue', () => {
    assert.deepEqual(cargarPwa({ soporta: false }).log, [
      'info:Service worker no disponible: la app funciona sin caché.',
    ]);
    assert.deepEqual(cargarPwa({ seguro: false }).log, [
      'info:Service worker requiere HTTPS o localhost: se omite el registro.',
    ]);
  });

  test('si el registro falla solo lo avisa en consola', async () => {
    const { log } = cargarPwa({ registro: 'falla' });
    await esperarMicrotareas();
    assert.deepEqual(log, ['register:sw.js', 'warn:No se pudo registrar el service worker:']);
  });

  test('una versión nueva instalada recarga una sola vez', async () => {
    const { log, oyentesRegistro, nuevo, almacen } = cargarPwa();
    await esperarMicrotareas();

    oyentesRegistro.updatefound();
    nuevo.state = 'installed';
    nuevo.oyentes.statechange();
    nuevo.oyentes.statechange();

    assert.deepEqual(log, ['register:sw.js', 'reload']);
    assert.equal(almacen['caza-recarga'], '1');
  });

  test('no recarga en la primera instalación (sin controlador) ni si ya recargó', async () => {
    for (const opciones of [{ controlador: false }, { yaRecargo: true }]) {
      const { log, oyentesRegistro, nuevo } = cargarPwa(opciones);
      await esperarMicrotareas();
      oyentesRegistro.updatefound();
      nuevo.state = 'installed';
      nuevo.oyentes.statechange();
      assert.deepEqual(log, ['register:sw.js'], JSON.stringify(opciones));
    }
  });

  test('si sessionStorage está bloqueado recarga igual', async () => {
    const { log, oyentesRegistro, nuevo } = cargarPwa({ sinStorage: true });
    await esperarMicrotareas();
    oyentesRegistro.updatefound();
    nuevo.state = 'installed';
    nuevo.oyentes.statechange();
    assert.deepEqual(log, ['register:sw.js', 'reload']);
  });
});

/** Carga app.js con una CazaApp falsa que registra cada llamada. */
function cargarApp({ sesion = null, permiso = 'granted', conAvisos = true } = {}) {
  const llamadas = [];
  const elementos = {};
  const $ = (selector) => {
    if (!elementos[selector]) {
      elementos[selector] = {
        oyentes: {},
        addEventListener(tipo, fn) {
          this.oyentes[tipo] = fn;
        },
      };
    }
    return elementos[selector];
  };
  const registrar = (nombre) => (...args) => llamadas.push([nombre, ...args]);
  const App = {
    $,
    estado: { sesion },
    intencion: { pendiente: null },
    avisar: registrar('avisar'),
    Avisos: conAvisos ? { pedirPermiso: async () => permiso } : null,
    // Regresión: el refactor 19e1463 quitó Iconos.pintar(document) y los
    // íconos fijos de index.html (buscador, barra lateral, encabezado) dejaron
    // de verse en la web publicada.
    Iconos: { pintar: (raiz) => llamadas.push(['pintarIconos', raiz === undefined]) },
    Navegacion: {
      crearTabsTeclado: (el) => llamadas.push(['crearTabsTeclado', el === $('#tabbar')]),
      crearEscape: (config) => llamadas.push(['crearEscape', Object.keys(config).join(',')]),
    },
    cambiarVista: registrar('cambiarVista'),
    abrirAuth: registrar('abrirAuth'),
    cerrarSesionApp: registrar('cerrarSesionApp'),
    renderAlertas: registrar('renderAlertas'),
    renderTodo: registrar('renderTodo'),
    renderInicio: registrar('renderInicio'),
    cargarOfertasReales: registrar('cargarOfertasReales'),
    restaurarSesion: registrar('restaurarSesion'),
    fichaAbierta: () => false,
    cerrarFicha: () => {},
    authAbierta: () => false,
    cancelarAuth: () => {},
  };
  vm.runInNewContext(leer('js/app.js'), { window: { CazaApp: App } });
  const clicTab = (vista) =>
    $('#tabbar').oyentes.click({ target: { closest: () => (vista ? { dataset: { vista } } : null) } });
  return { App, llamadas, $, clicTab };
}

describe('#52: arranque y enlaces de app.js', () => {
  test('al cargar engancha el teclado y Escape y pinta la app en orden', () => {
    const { llamadas } = cargarApp();
    assert.deepEqual(
      llamadas.map((l) => l.join(':')),
      [
        'pintarIconos:true',
        'crearTabsTeclado:true',
        'crearEscape:ficha,login',
        'renderTodo',
        'renderInicio',
        'cargarOfertasReales',
        'restaurarSesion',
      ],
    );
  });

  test('una pestaña cambia de vista; un clic fuera de pestañas no hace nada', () => {
    const { llamadas, clicTab } = cargarApp();
    llamadas.length = 0;

    clicTab('buscar');
    clicTab(null);

    assert.deepEqual(llamadas, [['cambiarVista', 'buscar']]);
  });

  test('Perfil sin sesión abre el login y deja la vista pendiente', () => {
    const { App, llamadas, clicTab } = cargarApp();
    llamadas.length = 0;

    clicTab('perfil');

    assert.deepEqual(llamadas, [['abrirAuth', 'login']]);
    App.intencion.pendiente();
    assert.deepEqual(llamadas.at(-1), ['cambiarVista', 'perfil']);
  });

  test('Perfil y avatar con sesión van directo al perfil', () => {
    const { llamadas, clicTab, $ } = cargarApp({ sesion: { uid: 'u1' } });
    llamadas.length = 0;

    clicTab('perfil');
    $('#btn-avatar').oyentes.click();

    assert.deepEqual(llamadas, [
      ['cambiarVista', 'perfil'],
      ['cambiarVista', 'perfil'],
    ]);
  });

  test('avatar sin sesión abre el login; guardados y salir van a su acción', () => {
    const { llamadas, $ } = cargarApp();
    llamadas.length = 0;

    $('#btn-avatar').oyentes.click();
    $('#btn-guardados').oyentes.click();
    $('#btn-salir-header').oyentes.click();

    assert.deepEqual(llamadas.map((l) => l[0] + ':' + (l[1] || '')), [
      'abrirAuth:login',
      'cambiarVista:favoritos',
      'cerrarSesionApp:',
    ]);
  });

  test('activar avisos informa el resultado del permiso y repinta alertas', async () => {
    for (const [permiso, mensaje] of [
      ['granted', 'Avisos activados.'],
      ['denied', 'Los avisos siguen bloqueados en este navegador.'],
    ]) {
      const { llamadas, $ } = cargarApp({ permiso });
      llamadas.length = 0;
      await $('#btn-activar-avisos').oyentes.click();
      assert.deepEqual(llamadas, [['avisar', mensaje], ['renderAlertas']], permiso);
    }
  });

  test('sin soporte de avisos el botón no hace nada', async () => {
    const { llamadas, $ } = cargarApp({ conAvisos: false });
    llamadas.length = 0;
    await $('#btn-activar-avisos').oyentes.click();
    assert.deepEqual(llamadas, []);
  });
});
