/* Service worker de Cazaofertas.
 * Estrategia:
 *  - Shell de la app (HTML, CSS, JS y manifest): cache-first con red de respaldo.
 *  - Imágenes: network-first, porque cambian y conviene verlas frescas.
 *  - Navegación: network-first con index.html en caché para el modo sin conexión.
 * El precache tolera archivos que todavía no existan: se guardan los que
 * respondan 200 y el resto se reintenta la próxima vez que se abra la app.
 */

const VERSION = 'cazaofertas-v1'; // el deploy de Pages la reemplaza por el SHA del commit
const CACHE = 'cazaofertas-' + VERSION;

const SHELL = [
  './',
  'index.html',
  'manifest.json',
  'css/estilos.css',
  'js/iconos.js',
  'js/datos.js',
  'js/util.js',
  'js/estado.js',
  'js/filtros.js',
  'js/cuentas.js',
  'js/componentes.js',
  'js/producto.js',
  'js/navegacion.js',
  'js/ofertas.js',
  'js/inicio.js',
  'js/textos.js',
  'js/pwa.js',
  'js/app.js',
];

async function precachear() {
  const cache = await caches.open(CACHE);
  await Promise.allSettled(
    SHELL.map(async (url) => {
      const respuesta = await fetch(url, { cache: 'reload' });
      if (respuesta.ok) await cache.put(url, respuesta);
      return respuesta.ok;
    })
  );
}

self.addEventListener('install', (evento) => {
  evento.waitUntil(precachear().then(() => self.skipWaiting()));
});

self.addEventListener('activate', (evento) => {
  evento.waitUntil(
    caches
      .keys()
      .then((claves) =>
        Promise.all(claves.filter((clave) => clave !== CACHE).map((clave) => caches.delete(clave)))
      )
      .then(() => self.clients.claim())
  );
});

async function redPrimero(peticion) {
  const cache = await caches.open(CACHE);
  try {
    const respuesta = await fetch(peticion);
    if (respuesta.ok) await cache.put(peticion, respuesta.clone());
    return respuesta;
  } catch (error) {
    const guardada = await cache.match(peticion);
    if (guardada) return guardada;
    throw error;
  }
}

async function cachePrimero(peticion) {
  const cache = await caches.open(CACHE);
  const guardada = await cache.match(peticion);
  if (guardada) return guardada;
  const respuesta = await fetch(peticion);
  if (respuesta.ok) await cache.put(peticion, respuesta.clone());
  return respuesta;
}

self.addEventListener('fetch', (evento) => {
  const peticion = evento.request;
  if (peticion.method !== 'GET') return;

  const url = new URL(peticion.url);
  if (url.origin !== self.location.origin) return;

  if (peticion.mode === 'navigate') {
    evento.respondWith(
      redPrimero(peticion).catch(async () => {
        const cache = await caches.open(CACHE);
        return (await cache.match('index.html')) || Response.error();
      })
    );
    return;
  }

  if (peticion.destination === 'image') {
    evento.respondWith(redPrimero(peticion));
    return;
  }

  // Los datos cambian seguido (ofertas reales): siempre red, caché de respaldo.
  if (url.pathname.indexOf('/datos/') !== -1) {
    evento.respondWith(redPrimero(peticion));
    return;
  }

  evento.respondWith(cachePrimero(peticion));
});
