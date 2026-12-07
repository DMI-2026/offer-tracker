// apps/api/src/servicios/archivosDatos.js
// Archivos JSON de datos que genera scripts/actualizar-ofertas.mjs
// (ofertas.json e historial.json). En el servidor, actualizar-ofertas.sh los
// baja de GitHub Pages a /datos; en desarrollo se leen de apps/web/datos.

const fs = require('node:fs/promises');
const path = require('node:path');

const RAIZ_REPO = path.resolve(__dirname, '../../../..');

/**
 * Ruta del archivo: la de la variable (absoluta, o relativa a la raíz del
 * repositorio) o, sin variable, `apps/web/datos/<archivo>`.
 * @param {string|undefined} configurada Valor de OFERTAS_JSON / HISTORIAL_JSON
 * @param {string} archivo Nombre por defecto dentro de apps/web/datos
 */
function resolverRutaDatos(configurada, archivo) {
  if (!configurada) return path.join(RAIZ_REPO, 'apps', 'web', 'datos', archivo);
  return path.isAbsolute(configurada) ? configurada : path.resolve(RAIZ_REPO, configurada);
}

/**
 * Lector con caché por ruta y fecha de modificación: el archivo se vuelve a
 * leer solo cuando el script lo reemplaza (cambia su mtime).
 */
function crearLectorJson() {
  const cache = new Map();
  return async function leerJson(ruta) {
    const info = await fs.stat(ruta);
    const previo = cache.get(ruta);
    if (previo && previo.mtimeMs === info.mtimeMs) return previo.datos;
    const datos = JSON.parse(await fs.readFile(ruta, 'utf8'));
    cache.set(ruta, { mtimeMs: info.mtimeMs, datos });
    return datos;
  };
}

module.exports = { resolverRutaDatos, crearLectorJson };
