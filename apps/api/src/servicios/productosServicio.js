// apps/api/src/servicios/productosServicio.js

const proveedorPrecios = require('./proveedorPreciosServicio');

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

/**
 * Obtiene el historial de precios de un producto para la gráfica de 30 días (H-02).
 * @param {string} productoId Identificador del producto
 * @returns {Array<object>}
 */
function obtenerHistorial(productoId) {
  if (!productoId || typeof productoId !== 'string') {
    return [];
  }

  // Si no coincide con un producto conocido, retorna vacío (H-02 criterio 2)
  if (productoId !== 'prod-001') {
    return [];
  }

  return [
    { fecha: '2026-10-15T00:00:00.000Z', precioCentavos: 58000, tienda: 'Mercado Libre' },
    { fecha: '2026-10-22T00:00:00.000Z', precioCentavos: 52000, tienda: 'Mercado Libre' },
    { fecha: '2026-10-30T00:00:00.000Z', precioCentavos: 49900, tienda: 'Mercado Libre' },
    { fecha: '2026-11-10T00:00:00.000Z', precioCentavos: 45000, tienda: 'Mercado Libre' },
  ];
}

/**
 * F3: intenta el proveedor real; si no está configurado o falla, usa el
 * catálogo simulado y reporta la fuente para que la UI pueda avisar.
 */
async function buscarOfertasRemotas(consulta, opciones) {
  const mock = () => ({
    ofertas: buscarOfertas(consulta),
    fuente: 'catalogo-simulado',
    aviso: null,
  });

  try {
    const proveedor = await proveedorPrecios.buscarEnProveedor(
      consulta,
      opciones,
    );
    if (!proveedor.configurado) return mock();
    return {
      ofertas: [...proveedor.ofertas].sort(
        (a, b) => a.precioCentavos - b.precioCentavos,
      ),
      fuente: proveedor.fuente || 'proveedor',
      aviso: null,
    };
  } catch (error) {
    // El detalle se queda en el log del servidor; al cliente solo un aviso.
    console.error('[productos] proveedor:', error.message);
    return {
      ...mock(),
      aviso: 'El proveedor de precios no respondió; se muestran datos de ejemplo.',
    };
  }
}

module.exports = {
  buscarOfertas,
  buscarOfertasRemotas,
  obtenerHistorial,
  normalizarTexto,
};
