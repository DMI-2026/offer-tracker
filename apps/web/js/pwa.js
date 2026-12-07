/* Registro del service worker de Cazaofertas.
 * Se registra en el evento load para no competir con la primera pintura.
 * Cuando hay una versión nueva muestra «Hay una versión nueva» con el botón
 * «Actualizar»; nunca recarga la página sin un clic.
 * Si el navegador no lo soporta o el contexto no es seguro (http en una IP
 * de la red local), solo se deja constancia en consola: la app sigue igual.
 */
(function () {
  'use strict';

  var RUTA = 'sw.js';

  function soportado() {
    return typeof navigator !== 'undefined' && 'serviceWorker' in navigator;
  }

  var avisoMostrado = false;

  /**
   * Versión nueva lista: se avisa y se recarga solo si la persona lo pide.
   * El cron de ofertas publica varias veces al día; recargar sin permiso
   * borraba lo que estuviera escribiendo (#109).
   */
  function avisarVersionNueva() {
    if (avisoMostrado || !document.body || !document.createElement) return;
    avisoMostrado = true;
    var aviso = document.createElement('div');
    aviso.className = 'aviso-version';
    aviso.setAttribute('role', 'status');
    var texto = document.createElement('span');
    texto.textContent = 'Hay una versión nueva.';
    var actualizar = document.createElement('button');
    actualizar.type = 'button';
    actualizar.className = 'btn btn-amarillo btn-sm';
    actualizar.textContent = 'Actualizar';
    actualizar.addEventListener('click', function () {
      window.location.reload();
    });
    var despues = document.createElement('button');
    despues.type = 'button';
    despues.className = 'btn btn-fantasma btn-sm';
    despues.textContent = 'Ahora no';
    despues.addEventListener('click', function () {
      aviso.remove();
    });
    aviso.appendChild(texto);
    aviso.appendChild(actualizar);
    aviso.appendChild(despues);
    document.body.appendChild(aviso);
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
            // Sin controlador es la primera instalación: no hay nada viejo.
            if (nuevo.state === 'installed' && navigator.serviceWorker.controller) {
              avisarVersionNueva();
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
