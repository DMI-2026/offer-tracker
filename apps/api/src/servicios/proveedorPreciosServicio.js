// apps/api/src/servicios/proveedorPreciosServicio.js
// F3: proveedor de precios de terceros detrás de un servicio. La URL y la
// credencial se leen del entorno; nunca se versionan. Si no hay URL, la API
// usa el catálogo simulado (comportamiento anterior).

const fs = require('node:fs/promises');
const path = require('node:path');
const { validarUrlHttps } = require('../dominio/validacion');

const URL_PROVEEDOR = process.env.PRECIOS_API_URL || '';
const CLAVE_PROVEEDOR = process.env.PRECIOS_API_KEY || '';
const TIEMPO_ESPERA_MS = Number(process.env.PRECIOS_TIMEOUT_MS || 5000);
const FORMATO = process.env.PRECIOS_PROVEEDOR || 'generico';
const RUTA_CONFIGURADA = process.env.OFERTAS_JSON || '';
const RUTA_OFERTAS = RUTA_CONFIGURADA
  ? path.isAbsolute(RUTA_CONFIGURADA)
    ? RUTA_CONFIGURADA
    : path.resolve(__dirname, '../../../..', RUTA_CONFIGURADA)
  : path.resolve(__dirname, '../../../web/datos/ofertas.json');

let cacheOfertas = { ruta: '', mtimeMs: 0, datos: null };
const cacheConsultas = new Map();
const TTL_CONSULTA_MS = Number(process.env.PRECIOS_CACHE_TTL_MS || 5 * 60 * 1000);

/** Lee el JSON una sola vez por versión del archivo (mtime). */
async function leerOfertas(ruta) {
  const info = await fs.stat(ruta);
  if (cacheOfertas.ruta === ruta && cacheOfertas.mtimeMs === info.mtimeMs && cacheOfertas.datos) {
    return cacheOfertas.datos;
  }
  const texto = await fs.readFile(ruta, 'utf8');
  const datos = JSON.parse(texto);
  cacheOfertas = { ruta, mtimeMs: info.mtimeMs, datos };
  return datos;
}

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
    validarUrlHttps(enlace) !== '' ||
    typeof actualizadoEn !== 'string' ||
    Number.isNaN(Date.parse(actualizadoEn)) ||
    (img !== undefined && img !== '' && (typeof img !== 'string' || validarUrlHttps(img) !== ''))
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

function normalizar(texto) {
  return String(texto || '')
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .trim();
}

/** Lee el JSON real generado por Sergio desde el RSS de Promodescuentos. */
async function buscarEnOfertasJson(consulta, { ruta = RUTA_OFERTAS, datos } = {}) {
  let paquete = datos;
  if (!paquete) {
    paquete = await leerOfertas(ruta);
  }
  if (!paquete || !Array.isArray(paquete.ofertas)) {
    throw new Error('El JSON de ofertas reales no es válido');
  }
  const q = normalizar(consulta);
  const coincidentes = paquete.ofertas.filter((oferta) => {
    if (!q) return true;
    return normalizar(
      `${oferta.titulo || ''} ${oferta.tienda || ''} ${oferta.categoria || ''}`,
    ).includes(q);
  });
  // Solo lo que coincide con la búsqueda. Antes se rellenaba con otras
  // ofertas del feed y la app comparaba (y marcaba «mejor») productos que no
  // tenían nada que ver con lo buscado.
  const seleccionadas = coincidentes.slice(0, 10);
  const validas = [];
  for (const oferta of seleccionadas) {
    try {
      validas.push(
        validarOferta({
          id: oferta.id,
          nombre: oferta.titulo,
          tienda: oferta.tienda,
          precioCentavos: oferta.precioCentavos,
          moneda: oferta.moneda,
          enlace: oferta.enlace,
          actualizadoEn: oferta.fecha || paquete.actualizadoEn,
          img: oferta.imagen
            ? 'https://images.weserv.nl/?url=' +
              encodeURIComponent(oferta.imagen) +
              '&w=400&output=jpg&q=80'
            : '',
        }),
      );
    } catch (error) {
      console.error('[productos] oferta inválida:', error.message);
    }
  }
  return validas;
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
    rutaOfertas = RUTA_OFERTAS,
    datosOfertas,
  } = {},
) {
  if (formato === 'promodescuentos') {
    const ofertas = await buscarEnOfertasJson(consulta, {
      ruta: rutaOfertas,
      datos: datosOfertas,
    });
    return { configurado: true, ofertas, fuente: 'promodescuentos' };
  }
  if (!url) return { configurado: false, ofertas: [] };
  if (!consulta || typeof consulta !== 'string' || !consulta.trim()) {
    return { configurado: true, ofertas: [] };
  }

  const destino = new URL(url);
  destino.searchParams.set('q', consulta.trim());
  const claveCache = `${destino.toString()}|${clave || ''}`;
  const enCache = cacheConsultas.get(claveCache);
  if (enCache && Date.now() - enCache.en <= TTL_CONSULTA_MS) {
    return { configurado: true, ofertas: enCache.ofertas, fuente: 'proveedor-cache' };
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
  if (!datos || !Array.isArray(datos.ofertas)) {
    throw new Error('Proveedor de precios devolvió una forma inesperada');
  }
  const validas = [];
  for (const oferta of datos.ofertas) {
    try {
      validas.push(validarOferta(oferta));
    } catch (error) {
      console.error('[productos] oferta inválida:', error.message);
    }
  }
  cacheConsultas.set(claveCache, { en: Date.now(), ofertas: validas });
  return { configurado: true, ofertas: validas, fuente: 'proveedor' };
}

/**
 * El paquete completo de ofertas.json (`OFERTAS_JSON`), con la misma caché por
 * mtime que la búsqueda. Lo usan los avisos de alertas (avisosServicio.js).
 */
async function leerOfertasDelDia(ruta = RUTA_OFERTAS) {
  const paquete = await leerOfertas(ruta);
  if (!paquete || !Array.isArray(paquete.ofertas)) {
    throw new Error('El JSON de ofertas reales no es válido');
  }
  return paquete;
}

module.exports = { buscarEnProveedor, leerOfertasDelDia, validarOferta };
