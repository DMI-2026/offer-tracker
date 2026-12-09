/* Iconos SVG en línea: evita dependencias externas y funciona sin red.
 * CazaIconos.pintar(raiz) coloca el icono en cada [data-icono] vacío.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) module.exports = fabrica();
  else raiz.CazaIconos = fabrica();
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var TRAZOS = {
    search: '<circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/>',
    x: '<path d="M18 6 6 18M6 6l12 12"/>',
    user: '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
    heart: '<path d="M20.8 5.6a5 5 0 0 0-7.1 0L12 7.3l-1.7-1.7a5 5 0 0 0-7.1 7.1l8.8 8.8 8.8-8.8a5 5 0 0 0 0-7.1Z"/>',
    bell: '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9M10 21h4"/>',
    package: '<path d="m12 2 9 5-9 5-9-5 9-5ZM3 7v10l9 5 9-5V7M12 12v10"/>',
    bag: '<path d="M6 8h12l1 13H5L6 8ZM9 8V6a3 3 0 0 1 6 0v2"/>',
    tag: '<path d="M3 12V4a1 1 0 0 1 1-1h8l9 9-9 9-9-9Z"/><circle cx="7.5" cy="7.5" r="1.2"/>',
    cart: '<circle cx="9" cy="20" r="1.5"/><circle cx="18" cy="20" r="1.5"/><path d="M2 3h3l2.5 12h11L21 7H6"/>',
    store: '<path d="M4 10v10h16V10M3 4h18l2 6a3 3 0 0 1-6 0 3 3 0 0 1-5 0 3 3 0 0 1-5 0 3 3 0 0 1-6 0l2-6Z"/>',
    zap: '<path d="M13 2 4 14h6l-1 8 9-12h-6l1-8Z"/>',
    flecha: '<path d="M5 12h14m-6-6 6 6-6 6"/>',
    ajustes: '<circle cx="12" cy="12" r="3"/><path d="M19 12a7 7 0 0 0-.1-1l2-1.6-2-3.4-2.4 1a7 7 0 0 0-1.7-1L14.6 3h-4L10 5a7 7 0 0 0-1.7 1L6 5l-2 3.4 2 1.6a7 7 0 0 0 0 2l-2 1.6L6 17l2.3-1a7 7 0 0 0 1.7 1l.6 2h4l.6-2a7 7 0 0 0 1.7-1l2.4 1 2-3.4-2-1.6a7 7 0 0 0 .1-1Z"/>',
    privacidad: '<path d="M12 2 4 5v6c0 5 3.4 9.2 8 11 4.6-1.8 8-6 8-11V5l-8-3Z"/><path d="m9 12 2 2 4-4"/>',
    salir: '<path d="M10 4H5v16h5M14 8l4 4-4 4M8 12h10"/>',
    check: '<path d="m4 12 5 5L20 6"/>',
    alerta: '<path d="M12 3 2 21h20L12 3ZM12 9v5m0 3h.01"/>',
    share: '<circle cx="18" cy="5" r="3"/><circle cx="6" cy="12" r="3"/><circle cx="18" cy="19" r="3"/><path d="m8.6 10.7 6.8-4.4M8.6 13.3l6.8 4.4"/>',
    camara: '<path d="M4 8h3l2-3h6l2 3h3v12H4V8Z"/><circle cx="12" cy="14" r="3.4"/>',
    ubicacion: '<path d="M12 21s7-6.2 7-11a7 7 0 1 0-14 0c0 4.8 7 11 7 11Z"/><circle cx="12" cy="10" r="2.4"/>',
    reporte: '<path d="M9 4h6v3H9z"/><path d="M7 6h10v15H7z"/><path d="M10 11h4M10 15h4"/>',
    documento: '<path d="M7 3h7l4 4v14H7V3Z"/><path d="M14 3v4h4"/>',
    mensaje: '<path d="M21 12a8 8 0 0 1-8 8H4l2-3a8 8 0 1 1 15-5Z"/>',
    filtro: '<path d="M3 5h18M6 12h12M10 19h4"/>',
  };

  function svg(nombre) {
    var trazo = TRAZOS[nombre] || TRAZOS.search;
    return (
      '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" ' +
      'stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" ' +
      'aria-hidden="true" focusable="false">' + trazo + '</svg>'
    );
  }

  function pintar(raiz) {
    var contenedor = raiz || document;
    var nodos = contenedor.querySelectorAll('[data-icono]:empty');
    Array.prototype.forEach.call(nodos, function (nodo) {
      nodo.innerHTML = svg(nodo.getAttribute('data-icono'));
    });
    return nodos.length;
  }

  return { svg: svg, pintar: pintar, TRAZOS: TRAZOS };
});
