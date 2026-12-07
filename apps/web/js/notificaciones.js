/* Avisos del navegador para las alertas de precio de la web.
 * La web revisa las alertas con las ofertas de hoy solo mientras la página
 * está abierta; los avisos push reales con la app cerrada requieren un
 * servicio de push (FCM/VAPID) que la web no tiene (la app Android sí).
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) module.exports = fabrica();
  else raiz.CazaAvisos = fabrica();
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  function soportadas() {
    return typeof window !== 'undefined' && 'Notification' in window;
  }

  function permiso() {
    if (!soportadas()) return 'no-soportado';
    return Notification.permission;
  }

  async function pedirPermiso() {
    if (!soportadas()) return 'no-soportado';
    if (Notification.permission === 'granted') return 'granted';
    try {
      return await Notification.requestPermission();
    } catch (error) {
      return 'denied';
    }
  }

  function conConstructor(titulo, opciones) {
    try {
      new Notification(titulo, opciones);
      return true;
    } catch (error) {
      // Chrome Android lanza TypeError: ahí solo sirve el service worker.
      return false;
    }
  }

  /**
   * Muestra un aviso. Devuelve una promesa con true si se mostró.
   * Con la página controlada por el service worker usa
   * registration.showNotification (lo único que funciona en Chrome Android);
   * si no, el constructor Notification donde exista. Al tocar el aviso, sw.js
   * enfoca o abre la web (notificationclick).
   */
  function mostrar(titulo, cuerpo, etiqueta) {
    if (!soportadas() || Notification.permission !== 'granted') return Promise.resolve(false);
    var opciones = {
      body: cuerpo,
      icon: 'assets/icono-192.png',
      // Una etiqueta por alerta: dos alertas no se pisan entre sí.
      tag: 'cazaofertas-' + (etiqueta || 'alerta'),
      renotify: false,
    };
    var sw = typeof navigator !== 'undefined' ? navigator.serviceWorker : null;
    // Sin controlador, ready puede no resolver nunca (SW no registrado).
    if (sw && sw.controller && sw.ready && typeof sw.ready.then === 'function') {
      return sw.ready
        .then(function (registro) {
          return registro.showNotification(titulo, opciones);
        })
        .then(
          function () {
            return true;
          },
          function () {
            return conConstructor(titulo, opciones);
          }
        );
    }
    return Promise.resolve(conConstructor(titulo, opciones));
  }

  return { soportadas, permiso, pedirPermiso, mostrar };
});
