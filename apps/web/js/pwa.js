/* Registro del service worker de Cazaofertas.
 * Se registra en el evento load para no competir con la primera pintura.
 * Si el navegador no lo soporta o el contexto no es seguro (http en una IP
 * de la red local), solo se deja constancia en consola: la app sigue igual.
 */
(function () {
  'use strict';

  var RUTA = 'sw.js';

  function soportado() {
    return typeof navigator !== 'undefined' && 'serviceWorker' in navigator;
  }

  function registrar() {
    if (!soportado()) {
      console.info('Service worker no disponible: la app funciona sin caché.');
      return;
    }
    if (typeof window !== 'undefined' && !window.isSecureContext) {
      console.info('Service worker requiere HTTPS o localhost: se omite el registro.');
      return;
    }

    navigator.serviceWorker
      .register(RUTA)
      .then(function (registro) {
        registro.addEventListener('updatefound', function () {
          var nuevo = registro.installing;
          if (!nuevo) return;
          nuevo.addEventListener('statechange', function () {
            if (nuevo.state === 'installed' && navigator.serviceWorker.controller) {
              // Versión nueva lista: recarga una sola vez para no servir caché vieja.
              try {
                if (!sessionStorage.getItem('caza-recarga')) {
                  sessionStorage.setItem('caza-recarga', '1');
                  window.location.reload();
                }
              } catch (error) {
                window.location.reload();
              }
            }
          });
        });
        return registro;
      })
      .catch(function (error) {
        console.warn('No se pudo registrar el service worker:', error);
      });
  }

  if (document.readyState === 'complete') registrar();
  else window.addEventListener('load', registrar);
})();
