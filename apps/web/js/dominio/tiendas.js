/* Mapeo único de tiendas para el feed de ofertas y la API (#54).
 *
 * Las tiendas del catálogo local conservan su clave (`amazon`, `mercado`…);
 * cualquier otra recibe `tienda-<nombre>` para que dos tiendas distintas
 * nunca compartan clave. El ícono es un dato aparte: antes se usaba el nombre
 * del ícono como clave y Steam, Cyberpuerta y DDTech terminaban mezcladas.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaTiendas = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var CONOCIDAS = {
    amazon: 'amazon',
    'mercado libre': 'mercado',
    liverpool: 'liverpool',
    walmart: 'walmart',
    coppel: 'coppel',
    sears: 'sears',
  };

  var ICONOS = {
    'bodega aurrera': 'cart',
    soriana: 'cart',
    chedraui: 'cart',
  };

  function normalizar(nombre) {
    return String(nombre == null ? '' : nombre)
      .normalize('NFD')
      .replace(/[̀-ͯ]/g, '')
      .trim()
      .toLowerCase();
  }

  /** Clave estable de una tienda a partir de su nombre visible. */
  function claveTienda(nombre) {
    var limpio = normalizar(nombre);
    if (CONOCIDAS[limpio]) return CONOCIDAS[limpio];
    var slug = limpio.replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
    return 'tienda-' + (slug || 'sin-nombre');
  }

  /**
   * Devuelve la clave de la tienda y, si no existe en `tiendas`, la agrega con
   * su nombre e ícono. No modifica una tienda ya registrada.
   */
  function registrarTienda(tiendas, nombre) {
    var clave = claveTienda(nombre);
    if (!tiendas[clave]) {
      var visible = String(nombre == null ? '' : nombre).trim();
      tiendas[clave] = {
        nombre: visible || 'Tienda',
        icono: ICONOS[normalizar(nombre)] || 'tag',
      };
    }
    return clave;
  }

  return { claveTienda: claveTienda, registrarTienda: registrarTienda };
});
