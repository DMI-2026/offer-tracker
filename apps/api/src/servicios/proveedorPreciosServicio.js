// apps/api/src/servicios/proveedorPreciosServicio.js
// F3: proveedor de precios de terceros detrás de un servicio. La URL y la
// credencial se leen del entorno; nunca se versionan. Si no hay URL, la API
// usa el catálogo simulado (comportamiento anterior).

const URL_PROVEEDOR = process.env.PRECIOS_API_URL || '';
const CLAVE_PROVEEDOR = process.env.PRECIOS_API_KEY || '';
const TIEMPO_ESPERA_MS = Number(process.env.PRECIOS_TIMEOUT_MS || 5000);
const FORMATO = process.env.PRECIOS_PROVEEDOR || 'generico';

// El caso está en español; DummyJSON busca en inglés.
const TRADUCCION = {
  audifonos: 'audio',
  'audífonos': 'audio',
  celular: 'phone',
  telefono: 'phone',
  'teléfono': 'phone',
  laptop: 'laptop',
  monitor: 'monitor',
  teclado: 'keyboard',
  silla: 'chair',
  tenis: 'shoes',
};

function validarOferta(cruda) {
  if (!cruda || typeof cruda !== 'object') {
    throw new Error('Oferta del proveedor inválida');
  }
  const { nombre, tienda, precioCentavos, moneda, enlace, actualizadoEn, img } = cruda;
  if (
    typeof nombre !== 'string' ||
    nombre.trim().length < 2 ||
    typeof tienda !== 'string' ||
    tienda.trim().length < 2 ||
    !Number.isInteger(precioCentavos) ||
    precioCentavos < 0 ||
    typeof moneda !== 'string' ||
    moneda.trim().length !== 3 ||
    typeof enlace !== 'string' ||
    !/^https:\/\//.test(enlace) ||
    typeof actualizadoEn !== 'string' ||
    Number.isNaN(Date.parse(actualizadoEn)) ||
    (img !== undefined && typeof img !== 'string')
  ) {
    throw new Error('Oferta del proveedor inválida');
  }
  return {
    id: cruda.id || nombre.trim().toLowerCase().replace(/\s+/g, '-'),
    nombre: nombre.trim(),
    tienda: tienda.trim(),
    precioCentavos,
    moneda: moneda.trim().toUpperCase(),
    enlace,
    actualizadoEn,
    ...(typeof img === 'string' ? { img } : {}),
  };
}

/** Adapta la respuesta pública de DummyJSON al contrato de Cazaofertas. */
function desdeDummyJson(datos) {
  if (!datos || !Array.isArray(datos.products)) {
    throw new Error('DummyJSON devolvió una forma inesperada');
  }
  return datos.products.map((producto) => {
    const precio = Number(producto.price);
    if (
      !producto ||
      typeof producto.title !== 'string' ||
      !Number.isFinite(precio) ||
      precio <= 0
    ) {
      throw new Error('Producto de DummyJSON inválido');
    }
    return {
      id: `dj-${producto.id}`,
      nombre: producto.title,
      tienda: producto.brand || 'DummyJSON',
      precioCentavos: Math.round(precio * 100),
      moneda: 'USD',
      enlace: `https://dummyjson.com/products/${producto.id}`,
      actualizadoEn: new Date().toISOString(),
      img: producto.thumbnail || producto.images?.[0] || '',
    };
  });
}

/**
 * Consulta al proveedor configurado. Devuelve {configurado, ofertas}.
 * Lanza error legible si la respuesta es inválida, no OK o expira.
 */
async function buscarEnProveedor(
  consulta,
  {
    fetchFn = globalThis.fetch,
    url = URL_PROVEEDOR,
    clave = CLAVE_PROVEEDOR,
    timeoutMs = TIEMPO_ESPERA_MS,
    formato = FORMATO,
  } = {},
) {
  if (!url) return { configurado: false, ofertas: [] };
  if (!consulta || typeof consulta !== 'string' || !consulta.trim()) {
    return { configurado: true, ofertas: [] };
  }

  const termino = consulta.trim().toLowerCase();
  const busqueda = formato === 'dummyjson' ? TRADUCCION[termino] || termino : termino;
  const destino = new URL(url);
  destino.searchParams.set('q', busqueda);
  if (formato === 'dummyjson' && !destino.searchParams.has('limit')) {
    destino.searchParams.set('limit', '10');
  }

  let respuesta;
  try {
    respuesta = await fetchFn(destino.toString(), {
      headers: clave ? { Authorization: `Bearer ${clave}` } : {},
      signal: AbortSignal.timeout(timeoutMs),
    });
  } catch (error) {
    throw new Error(`Proveedor de precios sin respuesta: ${error.message}`);
  }
  if (!respuesta.ok) {
    throw new Error(`Proveedor de precios respondió ${respuesta.status}`);
  }

  let datos;
  try {
    datos = await respuesta.json();
  } catch {
    throw new Error('Proveedor de precios devolvió JSON inválido');
  }
  const crudas = formato === 'dummyjson' ? desdeDummyJson(datos) : datos?.ofertas;
  if (!Array.isArray(crudas)) {
    throw new Error('Proveedor de precios devolvió una forma inesperada');
  }
  return {
    configurado: true,
    ofertas: crudas.map(validarOferta),
  };
}

module.exports = { buscarEnProveedor, validarOferta };
