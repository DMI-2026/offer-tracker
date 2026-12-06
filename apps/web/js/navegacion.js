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
  var TEXTO_OFFLINE = 'Sin conexión';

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

  var PASO_TABS = { ArrowRight: 1, ArrowLeft: -1 };

  /**
   * Pestaña destino según el patrón ARIA de tabs horizontales: las flechas
   * dan la vuelta, Home va a la primera y End a la última.
   * @returns {number} índice destino, o -1 si la tecla no aplica
   */
  function indiceTabDestino(actual, total, tecla) {
    if (!total) return -1;
    if (tecla === 'Home') return 0;
    if (tecla === 'End') return total - 1;
    if (PASO_TABS[tecla]) return (actual + PASO_TABS[tecla] + total) % total;
    return -1;
  }

  /**
   * Mueve el foco entre las pestañas de `lista` con el teclado. La activación
   * es manual (Enter o Espacio hacen clic), así llegar con flechas a «Perfil»
   * no abre el inicio de sesión. Solo la pestaña activa queda en el orden de
   * Tab, de modo que salir y volver a la barra regresa a ella.
   * @returns {Function} desinstalar
   */
  function crearTabsTeclado(lista) {
    function alPresionar(evento) {
      var tabs = Array.prototype.slice.call(lista.querySelectorAll('[role="tab"]'));
      var objetivo = evento.target;
      var tab = objetivo && typeof objetivo.closest === 'function' ? objetivo.closest('[role="tab"]') : null;
      var actual = tabs.indexOf(tab);
      if (actual < 0) return;
      var destino = indiceTabDestino(actual, tabs.length, evento.key);
      if (destino < 0) return;
      evento.preventDefault();
      tabs[destino].focus();
    }

    lista.addEventListener('keydown', alPresionar);
    return function desinstalar() {
      lista.removeEventListener('keydown', alPresionar);
    };
  }

  /**
   * Aviso fijo cuando el navegador pierde la conexión.
   * Escucha `offline` y `online`; al volver la red, el aviso se oculta solo.
   */
  function crearAvisoSinConexion(opciones) {
    var op = opciones || {};
    var ventana = op.ventana || (typeof window !== 'undefined' ? window : null);
    var doc = op.documento || (typeof document !== 'undefined' ? document : null);
    var texto = op.texto || TEXTO_OFFLINE;
    var aviso = null;

    function crear() {
      if (!doc || !doc.body) return null;
      aviso = doc.createElement('div');
      aviso.className = 'aviso-conexion';
      aviso.setAttribute('role', 'status');
      aviso.setAttribute('aria-live', 'polite');
      aviso.textContent = texto;
      aviso.style.position = 'fixed';
      aviso.style.left = '50%';
      aviso.style.bottom = '78px';
      aviso.style.transform = 'translateX(-50%)';
      aviso.style.zIndex = '120';
      aviso.style.padding = '9px 16px';
      aviso.style.borderRadius = '999px';
      aviso.style.background = 'var(--tinta, #241619)';
      aviso.style.color = 'var(--amarillo, #FFE600)';
      aviso.style.font = '600 13px/1.2 system-ui, sans-serif';
      aviso.style.boxShadow = '0 6px 18px rgba(36, 22, 25, .22)';
      aviso.style.pointerEvents = 'none';
      aviso.hidden = true;
      doc.body.appendChild(aviso);
      return aviso;
    }

    function mostrar() {
      var el = aviso || crear();
      if (el) el.hidden = false;
    }

    function ocultar() {
      if (aviso) aviso.hidden = true;
    }

    function alOffline() {
      mostrar();
    }

    function alOnline() {
      ocultar();
    }

    if (ventana && typeof ventana.addEventListener === 'function') {
      ventana.addEventListener('offline', alOffline);
      ventana.addEventListener('online', alOnline);
    }
    if (ventana && ventana.navigator && ventana.navigator.onLine === false) mostrar();

    return {
      mostrar: mostrar,
      ocultar: ocultar,
      elemento: function () {
        return aviso;
      },
      desinstalar: function () {
        if (ventana && typeof ventana.removeEventListener === 'function') {
          ventana.removeEventListener('offline', alOffline);
          ventana.removeEventListener('online', alOnline);
        }
        if (aviso && aviso.parentNode) aviso.parentNode.removeChild(aviso);
        aviso = null;
      },
    };
  }

  var api = {
    ORDEN: ORDEN,
    TEXTO_OFFLINE: TEXTO_OFFLINE,
    crearEscape: crearEscape,
    crearAvisoSinConexion: crearAvisoSinConexion,
    crearTabsTeclado: crearTabsTeclado,
    indiceTabDestino: indiceTabDestino,
    estaAbierto: estaAbierto,
    cerrar: cerrar,
  };

  // En el navegador el aviso queda activo al cargar el módulo; en Node no.
  if (
    typeof window !== 'undefined' &&
    typeof document !== 'undefined' &&
    !window.__cazaAvisoSinConexion
  ) {
    window.__cazaAvisoSinConexion = crearAvisoSinConexion();
  }

  return api;
});
