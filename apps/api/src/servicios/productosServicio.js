// apps/api/src/servicios/productosServicio.js

const proveedorPrecios = require('./proveedorPreciosServicio');
const { AppError } = require('../dominio/errors');
const { resolverRutaDatos, crearLectorJson } = require('./archivosDatos');

const RUTA_HISTORIAL = resolverRutaDatos(process.env.HISTORIAL_JSON, 'historial.json');
const leerHistorial = crearLectorJson();

const FUENTE_SIMULADA = 'catalogo-simulado';
const AVISO_SIN_PROVEEDOR =
  'Datos de ejemplo: no hay proveedor de precios configurado. Estos precios no son reales.';
const AVISO_PROVEEDOR_FALLO =
  'El proveedor de precios no respondió; se muestran datos de ejemplo.';

// Catálogo de ejemplo SOLO para desarrollo y pruebas: nunca se sirve en
// producción, y cuando se sirve la respuesta lo dice (fuente + aviso).
const OFERTAS_MOCK = [
  {
    id: 'prod-001',
    nombre: 'Audífonos Bluetooth Inalámbricos',
    tienda: 'Amazon',
    precioCentavos: 49900, // $499.00 MXN
    moneda: 'MXN',
    enlace: 'https://tienda1.ejemplo.com/audifonos',
    actualizadoEn: '2026-11-11T12:00:00.000Z',
  },
  {
    id: 'prod-001',
    nombre: 'Audífonos Bluetooth Inalámbricos',
    tienda: 'Mercado Libre',
    precioCentavos: 45000, // $450.00 MXN
    moneda: 'MXN',
    enlace: 'https://tienda2.ejemplo.com/audifonos',
    actualizadoEn: '2026-11-11T13:30:00.000Z',
  },
  {
    id: 'prod-001',
    nombre: 'Audífonos Bluetooth Inalámbricos',
    tienda: 'Liverpool',
    precioCentavos: 52000, // $520.00 MXN
    moneda: 'MXN',
    enlace: 'https://tienda3.ejemplo.com/audifonos',
    actualizadoEn: '2026-11-11T10:15:00.000Z',
  },
];

/**
 * Normaliza una cadena eliminando acentos y espacios adicionales para búsquedas flexibles.
 * @param {string} texto
 * @returns {string}
 */
function normalizarTexto(texto) {
  return texto
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .trim();
}

/**
 * Busca ofertas de productos por término de consulta y las ordena de menor a mayor precio.
 * Criterio H-01: al buscar "audífonos" devuelve al menos 3 tiendas distintas ordenadas por precio.
 * Criterio M-01: precios en centavos enteros con moneda explícita.
 *
 * @param {string} consulta Término de búsqueda
 * @returns {Array<object>} Lista de ofertas ordenadas de menor a mayor precio
 */
function buscarOfertas(consulta) {
  if (!consulta || typeof consulta !== 'string' || consulta.trim() === '') {
    return [];
  }

  const termino = normalizarTexto(consulta);
  const resultados = OFERTAS_MOCK.filter((oferta) =>
    normalizarTexto(oferta.nombre).includes(termino)
  );

  // Ordenar de menor a mayor precio (criterio H-01)
  return [...resultados].sort((a, b) => a.precioCentavos - b.precioCentavos);
}

const FECHA_DIA = /^\d{4}-\d{2}-\d{2}$/;

/**
 * Clave de la serie en historial.json: el número de la oferta en
 * Promodescuentos. Acepta la clave sola («1216073») o el id que devuelve
 * /api/productos («po-1216073», o el formato anterior «r7-1216073»).
 */
function claveHistorial(productoId) {
  const id = String(productoId || '').trim();
  const deOferta = id.match(/^(?:po|r\d+)-(\d+)$/);
  return deOferta ? deOferta[1] : id;
}

/**
 * Historial real de precios de un producto (H-02), leído de historial.json
 * (HISTORIAL_JSON; mismo formato que apps/web/datos/historial.json:
 * `{actualizadoEn, series: {<clave>: [{d: 'AAAA-MM-DD', p: centavos}]}}`).
 * Nunca inventa puntos: sin archivo, con archivo dañado o sin serie para el
 * producto, devuelve la lista vacía con fuente `sin-historial`.
 *
 * @param {string} productoId Clave del producto o id de oferta de la API
 * @param {{ruta?: string}} [opciones]
 * @returns {Promise<{fuente: string, historial: Array<{fecha: string, precioCentavos: number}>, actualizadoEn?: string}>}
 */
async function obtenerHistorial(productoId, { ruta = RUTA_HISTORIAL } = {}) {
  const vacio = { fuente: 'sin-historial', historial: [] };
  if (!productoId || typeof productoId !== 'string') return vacio;

  let paquete;
  try {
    paquete = await leerHistorial(ruta);
  } catch (error) {
    // Sin archivo o JSON dañado: se registra el código, nunca la ruta.
    console.error('[productos] historial no disponible:', error.code || error.name);
    return vacio;
  }
  const series = paquete && paquete.series;
  if (!series || typeof series !== 'object' || Array.isArray(series)) return vacio;

  const clave = claveHistorial(productoId);
  if (!Object.prototype.hasOwnProperty.call(series, clave)) return vacio;
  const puntos = Array.isArray(series[clave]) ? series[clave] : [];
  const historial = puntos
    .filter(
      (punto) =>
        punto &&
        typeof punto.d === 'string' &&
        FECHA_DIA.test(punto.d) &&
        !Number.isNaN(Date.parse(punto.d)) &&
        Number.isSafeInteger(punto.p) &&
        punto.p > 0,
    )
    .map((punto) => ({ fecha: punto.d, precioCentavos: punto.p }));
  if (!historial.length) return vacio;

  return {
    fuente: 'historial-real',
    historial,
    ...(typeof paquete.actualizadoEn === 'string' ? { actualizadoEn: paquete.actualizadoEn } : {}),
  };
}

function sinDatos() {
  return new AppError('No hay datos de ofertas disponibles. Intenta más tarde.', {
    estado: 503,
    codigo: 'SIN_DATOS',
  });
}

/**
 * F3: intenta el proveedor real. Si no está configurado o falla:
 * - en producción (NODE_ENV=production) lanza 503 SIN_DATOS: nunca se sirve
 *   el catálogo de ejemplo como si fueran precios reales;
 * - fuera de producción usa el catálogo de ejemplo, siempre con
 *   `fuente: 'catalogo-simulado'` y un `aviso` explícito.
 *
 * @param {string} consulta
 * @param {object} [opciones] Opciones del proveedor; `produccion` (boolean)
 *   sustituye a NODE_ENV en pruebas.
 */
async function buscarOfertasRemotas(consulta, opciones = {}) {
  const produccion =
    typeof (opciones && opciones.produccion) === 'boolean'
      ? opciones.produccion
      : process.env.NODE_ENV === 'production';
  const respaldo = (aviso) => {
    if (produccion) throw sinDatos();
    return { ofertas: buscarOfertas(consulta), fuente: FUENTE_SIMULADA, aviso };
  };

  let proveedor;
  try {
    proveedor = await proveedorPrecios.buscarEnProveedor(consulta, opciones);
  } catch (error) {
    // El detalle se queda en el log del servidor; al cliente solo un aviso.
    console.error('[productos] proveedor:', error.message);
    return respaldo(AVISO_PROVEEDOR_FALLO);
  }
  if (!proveedor.configurado) return respaldo(AVISO_SIN_PROVEEDOR);
  return {
    ofertas: [...proveedor.ofertas].sort((a, b) => a.precioCentavos - b.precioCentavos),
    fuente: proveedor.fuente || 'proveedor',
    aviso: null,
  };
}

module.exports = {
  buscarOfertas,
  buscarOfertasRemotas,
  obtenerHistorial,
  normalizarTexto,
};
