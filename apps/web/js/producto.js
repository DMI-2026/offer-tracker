/* Ficha de producto: foco accesible dentro del modal.
 *
 * Al abrir la ficha el foco se mueve al botón de cerrar; mientras está abierta,
 * Tab y Shift+Tab dan vueltas dentro del modal sin escaparse al fondo; al
 * cerrar, el foco vuelve al elemento que lo tenía antes (la tarjeta o el botón
 * que abrió la ficha).
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaProducto = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var SELECTOR =
    'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), ' +
    'textarea:not([disabled]), [tabindex]:not([tabindex="-1"])';

  function enfocables(contenedor) {
    if (!contenedor || typeof contenedor.querySelectorAll !== 'function') return [];
    return Array.prototype.filter.call(contenedor.querySelectorAll(SELECTOR), function (el) {
      return el.offsetParent !== null || el === document.activeElement;
    });
  }

  function esVisible(el) {
    return !!(el && typeof el.focus === 'function' && el.isConnected);
  }

  /**
   * Crea la trampa de foco de un modal.
   * @param {HTMLElement} contenedor panel del modal.
   * @param {{botonCerrar?: HTMLElement, alCerrar?: Function}} opciones
   */
  function crearTrampaFoco(contenedor, opciones) {
    var op = opciones || {};
    var anterior = null;
    var activa = false;

    function alPresionarTecla(evento) {
      if (!activa || evento.key !== 'Tab') return;
      var lista = enfocables(contenedor);
      if (!lista.length) {
        evento.preventDefault();
        contenedor.focus();
        return;
      }
      var primero = lista[0];
      var ultimo = lista[lista.length - 1];
      var actual = document.activeElement;

      if (evento.shiftKey && (actual === primero || actual === contenedor)) {
        evento.preventDefault();
        ultimo.focus();
      } else if (!evento.shiftKey && actual === ultimo) {
        evento.preventDefault();
        primero.focus();
      }
    }

    function abrir() {
      if (activa || typeof document === 'undefined') return;
      activa = true;
      anterior = document.activeElement;

      if (!contenedor.hasAttribute('tabindex')) contenedor.setAttribute('tabindex', '-1');
      var destino = op.botonCerrar || enfocables(contenedor)[0] || contenedor;
      if (destino && typeof destino.focus === 'function') {
        destino.focus({ preventScroll: true });
      }
      contenedor.addEventListener('keydown', alPresionarTecla);
    }

    function cerrar() {
      if (!activa) return;
      activa = false;
      contenedor.removeEventListener('keydown', alPresionarTecla);
      if (esVisible(anterior)) anterior.focus({ preventScroll: true });
      anterior = null;
      if (typeof op.alCerrar === 'function') op.alCerrar();
    }

    return {
      abrir: abrir,
      cerrar: cerrar,
      estaActiva: function () {
        return activa;
      },
      enfocables: function () {
        return enfocables(contenedor);
      },
    };
  }

  return { crearTrampaFoco: crearTrampaFoco, enfocables: enfocables };
});
