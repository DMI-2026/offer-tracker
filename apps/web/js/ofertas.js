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
      return datos;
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

  function imagenProxy(url, ancho) {
    if (!url) return '';
    const w = ancho || 360;
    // El feed solo trae miniaturas de 150px; se pide la variante de 300px.
    const grande = url.replace('/150x150/', '/300x300/');
    return 'https://images.weserv.nl/?url=' + encodeURIComponent(grande) + '&w=' + w + '&output=jpg&q=82';
  }

  return { cargar, cargarHistorial, filtrar, minutosDesde, imagenProxy, esHttps, DEFAULT_URL, HISTORIAL_URL };
});
