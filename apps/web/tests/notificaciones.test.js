// apps/web/tests/notificaciones.test.js
// #109: js/notificaciones.js en un contexto aislado. En Chrome Android
// `new Notification()` lanza TypeError; el aviso debe salir por el service
// worker (registration.showNotification) y usar el constructor solo como
// respaldo donde exista.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const FUENTE = fs.readFileSync(path.join(__dirname, '..', 'js', 'notificaciones.js'), 'utf8');

function cargarAvisos({ permiso = 'granted', constructorLanza = false, sw = 'activo', showFalla = false } = {}) {
  const log = [];
  function Notification(titulo, opciones) {
    if (constructorLanza) throw new TypeError('Illegal constructor. Use ServiceWorkerRegistration.showNotification() instead.');
    log.push(['constructor', titulo, opciones.body]);
  }
  Notification.permission = permiso;
  Notification.requestPermission = async () => permiso;
  const registro = {
    showNotification(titulo, opciones) {
      if (showFalla) return Promise.reject(new Error('sin permiso en el SW'));
      log.push(['sw', titulo, opciones.body, opciones.tag]);
      return Promise.resolve();
    },
  };
  let serviceWorker;
  if (sw === 'activo') serviceWorker = { controller: {}, ready: Promise.resolve(registro) };
  // Registrado pero la página aún no está controlada: ready podría no resolver nunca.
  if (sw === 'sin-control') serviceWorker = { controller: null, ready: new Promise(() => {}) };
  const window = { Notification };
  const contexto = { window, Notification, navigator: serviceWorker ? { serviceWorker } : {}, console };
  contexto.globalThis = contexto;
  vm.runInNewContext(FUENTE, contexto);
  return { Avisos: contexto.CazaAvisos, log };
}

describe('#109: avisos del navegador', () => {
  test('con service worker activo usa registration.showNotification', async () => {
    const { Avisos, log } = cargarAvisos({ constructorLanza: true });
    assert.equal(await Avisos.mostrar('Precio alcanzado', 'TV a $900', 'a-1'), true);
    assert.deepEqual(log, [['sw', 'Precio alcanzado', 'TV a $900', 'cazaofertas-a-1']]);
  });

  test('sin service worker usa el constructor donde existe', async () => {
    const { Avisos, log } = cargarAvisos({ sw: 'ninguno' });
    assert.equal(await Avisos.mostrar('Precio alcanzado', 'TV a $900'), true);
    assert.deepEqual(log, [['constructor', 'Precio alcanzado', 'TV a $900']]);
  });

  test('sin página controlada no espera a ready (no se cuelga) y usa el constructor', async () => {
    const { Avisos, log } = cargarAvisos({ sw: 'sin-control' });
    assert.equal(await Avisos.mostrar('Precio alcanzado', 'TV'), true);
    assert.equal(log[0][0], 'constructor');
  });

  test('si el constructor lanza (Chrome Android sin SW) devuelve false, sin excepción', async () => {
    const { Avisos } = cargarAvisos({ sw: 'ninguno', constructorLanza: true });
    assert.equal(await Avisos.mostrar('Precio alcanzado', 'TV'), false);
  });

  test('si showNotification falla intenta el constructor', async () => {
    const { Avisos, log } = cargarAvisos({ showFalla: true });
    assert.equal(await Avisos.mostrar('Precio alcanzado', 'TV'), true);
    assert.deepEqual(log, [['constructor', 'Precio alcanzado', 'TV']]);
  });

  test('sin permiso no muestra nada', async () => {
    const { Avisos, log } = cargarAvisos({ permiso: 'denied' });
    assert.equal(await Avisos.mostrar('Precio alcanzado', 'TV'), false);
    assert.deepEqual(log, []);
  });
});
