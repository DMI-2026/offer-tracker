/* Componentes reutilizables de la app web.
 * Por ahora: imágenes de producto con carga diferida y respaldo cuando la
 * foto no está disponible (red caída, URL vencida o Unsplash bloqueado).
 * El respaldo es un fondo arena con el icono de Cazaofertas, sin depender de
 * una hoja de estilos: los estilos van en línea para que funcione igual si
 * el CSS tarda en cargar.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaComponentes = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var CLASE_RESPALDO = 'img-respaldo';
  var TRANSPARENTE =
    'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7';

  var ICONO =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" ' +
    'stroke-linecap="round" stroke-linejoin="round" width="22" height="22" aria-hidden="true">' +
    '<path d="M13 2 4 14h6l-1 8 9-12h-6l1-8Z"/></svg>';

  function escaparAtributo(texto) {
    return String(texto == null ? '' : texto)
      .replace(/&/g, '&amp;')
      .replace(/"/g, '&quot;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;');
  }

  /** HTML de una imagen de producto lista para el respaldo. */
  function crearImagen(src, alt, opciones) {
    var op = opciones || {};
    var clases = 'img-producto' + (op.clase ? ' ' + op.clase : '');
    if (!src) {
      // alt === '' marca la imagen como decorativa, igual que en <img alt="">.
      if (alt === '') return '<span class="img-vacia" aria-hidden="true" data-icono="tag"></span>';
      return '<span class="img-vacia" role="img" aria-label="' + escaparAtributo(alt || 'Producto') + '" data-icono="tag"></span>';
    }
    return (
      '<img src="' +
      escaparAtributo(src) +
      '" alt="' +
      escaparAtributo(alt) +
      '" referrerpolicy="no-referrer" loading="' +
      (op.cargando || 'lazy') +
      '" decoding="async" class="' +
      clases +
      '" data-img="1">'
    );
  }

  /** Marca la imagen con el fondo arena y coloca el icono encima. */
  function marcarError(img) {
    if (!img || img.dataset.error === '1') return false;
    img.dataset.error = '1';
    img.classList.add(CLASE_RESPALDO);
    img.style.objectFit = 'contain';
    img.style.padding = '18%';
    img.style.boxSizing = 'border-box';
    img.style.background = 'var(--arena, #EFEAE3)';
    img.src = TRANSPARENTE;

    if (typeof document === 'undefined' || !img.parentElement) return true;

    var caja = img.parentElement;
    if (typeof getComputedStyle === 'function' && getComputedStyle(caja).position === 'static') {
      caja.style.position = 'relative';
    }
    if (!caja.querySelector('.' + CLASE_RESPALDO + '-icono')) {
      var icono = document.createElement('span');
      icono.className = CLASE_RESPALDO + '-icono';
      icono.setAttribute('aria-hidden', 'true');
      icono.style.position = 'absolute';
      icono.style.inset = '0';
      icono.style.display = 'grid';
      icono.style.placeItems = 'center';
      icono.style.color = 'var(--muted, #85837D)';
      icono.style.pointerEvents = 'none';
      icono.innerHTML = ICONO;
      caja.appendChild(icono);
    }
    return true;
  }

  function manejarError(evento) {
    var objetivo = evento && (evento.currentTarget || evento.target);
    return marcarError(objetivo);
  }

  /** Engancha el respaldo a todas las imágenes de un contenedor. */
  function engancharImagenes(raiz) {
    if (typeof document === 'undefined') return 0;
    var contenedor = raiz || document;
    var imagenes = contenedor.querySelectorAll('img:not([data-img-enlazada])');
    Array.prototype.forEach.call(imagenes, function (img) {
      img.dataset.imgEnlazada = '1';
      img.addEventListener('error', manejarError, { once: true });
      img.addEventListener(
        'load',
        function () {
          img.dataset.cargada = '1';
        },
        { once: true },
      );
      if (img.complete && img.naturalWidth > 0) img.dataset.cargada = '1';
      if (img.complete && img.naturalWidth === 0) marcarError(img);
    });
    return imagenes.length;
  }

  /**
   * Garantiza que las imágenes de un contenedor apliquen carga diferida
   * (loading='lazy') y decodificación asíncrona (decoding='async').
   */
  function asegurarCargaDiferida(raiz) {
    if (typeof document === 'undefined') return 0;
    var contenedor = raiz || document;
    var imagenes = contenedor.querySelectorAll('img');
    var total = 0;
    Array.prototype.forEach.call(imagenes, function (img) {
      if (!img.getAttribute('loading')) {
        img.setAttribute('loading', 'lazy');
        total++;
      }
      if (!img.getAttribute('decoding')) {
        img.setAttribute('decoding', 'async');
        total++;
      }
    });
    return total;
  }

  return {
    crearImagen: crearImagen,
    marcarError: marcarError,
    manejarError: manejarError,
    engancharImagenes: engancharImagenes,
    asegurarCargaDiferida: asegurarCargaDiferida,
  };
});
