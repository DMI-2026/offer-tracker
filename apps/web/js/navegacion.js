/* Navegación y cierre con teclado.
 *
 * Escape cierra en orden de profundidad: primero la ficha del producto,
 * después el panel de filtros y al final el modal de sesión. Si ninguno está
 * abierto, la tecla no hace nada. El orden importa: cerrar el login con la
 * ficha abierta dejaría al usuario sin contexto.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaNavegacion = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var ORDEN = ['ficha', 'filtros', 'login'];

  /** Acepta un booleano, una función, un elemento con .abierto o un objeto con estaAbierta(). */
  function estaAbierto(panel) {
    if (!panel) return false;
    if (typeof panel === 'boolean') return panel;
    if (typeof panel === 'function') return !!panel();
    if (typeof panel.estaAbierta === 'function') return !!panel.estaAbierta();
    if (typeof panel.estaActiva === 'function') return !!panel.estaActiva();
    if (panel.classList && typeof panel.classList.contains === 'function') {
      return panel.classList.contains('abierto');
    }
    if (panel.el && panel.el.classList) return panel.el.classList.contains('abierto');
    return false;
  }

  function cerrar(panel) {
    if (!panel) return false;
    if (typeof panel.cerrar === 'function') {
      panel.cerrar();
      return true;
    }
    if (typeof panel === 'function') {
      panel();
      return true;
    }
    if (panel.classList && typeof panel.classList.remove === 'function') {
      panel.classList.remove('abierto');
      if (panel.setAttribute) panel.setAttribute('aria-hidden', 'true');
      return true;
    }
    return false;
  }

  /**
   * Instala el manejador de Escape.
   * @param {{ficha?: any, filtros?: any, login?: any}} paneles
   * @param {Document} documento
   * @returns {Function} desinstalar
   */
  function crearEscape(paneles, documento) {
    var doc = documento || (typeof document !== 'undefined' ? document : null);
    var config = paneles || {};

    function alPresionar(evento) {
      if (!evento || (evento.key !== 'Escape' && evento.key !== 'Esc')) return;
      for (var i = 0; i < ORDEN.length; i++) {
        var panel = config[ORDEN[i]];
        if (estaAbierto(panel)) {
          cerrar(panel);
          evento.preventDefault();
          return;
        }
      }
    }

    if (doc && typeof doc.addEventListener === 'function') {
      doc.addEventListener('keydown', alPresionar);
    }

    return function desinstalar() {
      if (doc && typeof doc.removeEventListener === 'function') {
        doc.removeEventListener('keydown', alPresionar);
      }
    };
  }

  return {
    ORDEN: ORDEN,
    crearEscape: crearEscape,
    estaAbierto: estaAbierto,
    cerrar: cerrar,
  };
});
