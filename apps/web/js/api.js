/* Cliente de la API Express para la web. Si la API no está disponible,
 * app.js conserva el catálogo local como respaldo.
 */
(function (raiz) {
  'use strict';

  var BASE = String(raiz.CAZA_API_URL || '').replace(/\/$/, '');

  function claveTienda(nombre) {
    var mapa = {
      amazon: 'amazon',
      'mercado libre': 'mercado',
      liverpool: 'liverpool',
      walmart: 'walmart',
      coppel: 'coppel',
      sears: 'sears',
      cyberpuerta: 'tag',
      ddtech: 'tag',
    };
    return (
      mapa[String(nombre).toLowerCase()] ||
      'api-' + String(nombre).toLowerCase().replace(/[^a-z0-9]+/g, '-')
    );
  }

  function minutosDesde(fecha) {
    var diff = Date.now() - Date.parse(fecha);
    if (!isFinite(diff) || diff < 0) return 0;
    return Math.max(1, Math.round(diff / 60000));
  }

  function convertir(ofertas, catalogoLocal) {
    var productos = [];
    var porNombre = {};
    ofertas.forEach(function (oferta) {
      if (!oferta || typeof oferta.nombre !== 'string') return;
      var nombre = oferta.nombre.trim();
      if (!nombre) return;
      var clave = nombre.toLowerCase();
      if (!porNombre[clave]) {
        var local = (catalogoLocal || []).find(function (p) {
          return p.nombre.toLowerCase() === clave;
        });
        porNombre[clave] = {
          id: oferta.id || 'api-' + clave.replace(/\s+/g, '-'),
          nombre: nombre,
          marca: local ? local.marca : 'API',
          categoria: local ? local.categoria : 'Otros',
          img: raiz.CAZA_MOSTRAR_IMAGENES_FEED === true && raiz.CazaOfertas && raiz.CazaOfertas.esHttps((local && local.img) || oferta.img) ? ((local && local.img) || oferta.img || '') : '',
          desc: local ? local.desc : 'Oferta obtenida de la API.',
          ofertas: [],
        };
        productos.push(porNombre[clave]);
      }
      var tienda = claveTienda(oferta.tienda || 'Tienda');
      if (!raiz.CazaDatos.TIENDAS[tienda]) {
        raiz.CazaDatos.TIENDAS[tienda] = {
          nombre: oferta.tienda || 'Tienda',
          icono: 'tag',
        };
      }
      porNombre[clave].ofertas.push({
        t: tienda,
        precio: Number(oferta.precioCentavos) || 0,
        envio: 0,
        sinEnvio: true,
        hace: minutosDesde(oferta.actualizadoEn),
      });
    });
    return productos;
  }

  async function buscar(consulta, catalogoLocal) {
    var url = new URL('/api/productos', BASE);
    url.searchParams.set('q', consulta || '');
    var respuesta = await fetch(url.toString(), {
      signal: AbortSignal.timeout(5000),
    });
    if (!respuesta.ok) throw new Error('API no disponible');
    var datos = await respuesta.json();
    if (!datos || !Array.isArray(datos.ofertas)) {
      throw new Error('Respuesta inválida de la API');
    }
    return {
      productos: convertir(datos.ofertas, catalogoLocal),
      fuente: datos.fuente || 'api',
      aviso: datos.aviso || null,
    };
  }

  // Sin URL configurada la API se omite: la web usa el JSON de ofertas.
  if (BASE) raiz.CazaApi = { buscar: buscar, BASE: BASE };
})(typeof globalThis !== 'undefined' ? globalThis : this);
