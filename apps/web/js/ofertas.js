/* Ofertas reales: lee el JSON que genera scripts/actualizar-ofertas.mjs.
 *
 * El archivo vive junto a la web (mismo origen), así que no hace falta
 * backend ni CORS: se descarga una vez y se filtra en memoria.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica(require('./util.js'));
  } else {
    raiz.CazaOfertas = fabrica(raiz.CazaUtil);
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function (Util) {
  'use strict';

  const DEFAULT_URL = 'datos/ofertas.json';
  const HISTORIAL_URL = 'datos/historial.json';

  /** Descarga el paquete de ofertas. Devuelve null si no se puede. */
  async function cargar(opciones) {
    const op = opciones || {};
    const url = op.url || DEFAULT_URL;
    const fetchFn = op.fetchFn || (typeof fetch === 'function' ? fetch : null);
    if (!fetchFn) return null;
    try {
      const respuesta = await fetchFn(url, { cache: 'no-store' });
      if (!respuesta.ok) return null;
      const datos = await respuesta.json();
      if (!datos || !Array.isArray(datos.ofertas)) return null;
      return { ...datos, ofertas: datos.ofertas.filter(validarItemFeed) };
    } catch (error) {
      return null;
    }
  }

  /** Descarga el historial de precios registrado por el script de ofertas. */
  async function cargarHistorial(opciones) {
    const op = opciones || {};
    const url = op.url || HISTORIAL_URL;
    const fetchFn = op.fetchFn || (typeof fetch === 'function' ? fetch : null);
    if (!fetchFn) return null;
    try {
      const respuesta = await fetchFn(url, { cache: 'no-store' });
      if (!respuesta.ok) return null;
      const datos = await respuesta.json();
      if (!datos || typeof datos.series !== 'object' || !datos.series) return null;
      return datos.series;
    } catch (error) {
      return null;
    }
  }

  /** Filtra por texto libre sobre título, tienda y categoría. */
  function filtrar(ofertas, consulta, tienda) {
    const lista = Array.isArray(ofertas) ? ofertas : [];
    const q = Util.normalizar(consulta || '');
    const t = Util.normalizar(tienda || '');
    return lista.filter(function (oferta) {
      if (t && Util.normalizar(oferta.tienda) !== t) return false;
      if (!q) return true;
      const texto = Util.normalizar(
        (oferta.titulo || '') + ' ' + (oferta.tienda || '') + ' ' + (oferta.categoria || ''),
      );
      return texto.indexOf(q) !== -1;
    });
  }

  /** Minutos transcurridos desde una fecha ISO. */
  function minutosDesde(fecha, ahora) {
    const cuando = Date.parse(fecha);
    if (Number.isNaN(cuando)) return null;
    const ahoraMs = ahora ? ahora.getTime() : Date.now();
    return Math.max(0, Math.round((ahoraMs - cuando) / 60000));
  }

  /** Las tiendas bloquean hotlinks (CORP), así que se pasa por un proxy de imágenes. */
  function esHttps(valor) {
    try {
      return new URL(String(valor)).protocol === 'https:';
    } catch (error) {
      return false;
    }
  }

  // precioCentavos es un entero en centavos (M-01): $12.30 llega como 1230.
  // Un 12.3 aquí significa centavos fraccionarios, no un precio con decimales.
  function esPrecioValido(valor) {
    return typeof valor === 'number' && Number.isInteger(valor) && valor > 0;
  }

  /**
   * Integridad del feed: descarta ítems incompletos o con enlaces inseguros
   * antes de que lleguen a las tarjetas.
   */
  function validarItemFeed(item) {
    if (!item || typeof item !== 'object') return false;
    if (typeof item.titulo !== 'string' || item.titulo.trim().length < 2) return false;
    if (typeof item.tienda !== 'string' || item.tienda.trim().length < 2) return false;
    if (!esPrecioValido(item.precioCentavos)) return false;
    if (!esHttps(item.enlace)) return false;
    if (item.imagen && !esHttps(item.imagen)) return false;
    return true;
  }

  function imagenProxy(url, ancho) {
    if (!url || !esHttps(url)) return '';
    const w = ancho || 360;
    // El feed solo trae miniaturas de 150px; se pide la variante de 300px.
    const grande = url.replace('/150x150/', '/300x300/');
    return 'https://images.weserv.nl/?url=' + encodeURIComponent(grande) + '&w=' + w + '&output=jpg&q=82';
  }

  return { cargar, cargarHistorial, filtrar, validarItemFeed, minutosDesde, imagenProxy, esHttps, DEFAULT_URL, HISTORIAL_URL };
});
