/* Avisos del navegador para las alertas de precio.
 * Funcionan mientras la app está abierta o en segundo plano inmediato; los
 * avisos push reales con la app cerrada requieren un servicio de push
 * (FCM/VAPID) configurado en el servidor.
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

  function mostrar(titulo, cuerpo) {
    if (!soportadas() || Notification.permission !== 'granted') return false;
    try {
      new Notification(titulo, {
        body: cuerpo,
        icon: 'assets/icono-192.png',
        tag: 'cazaofertas-alerta',
        renotify: false,
      });
      return true;
    } catch (error) {
      return false;
    }
  }

  return { soportadas, permiso, pedirPermiso, mostrar };
});
