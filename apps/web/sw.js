/* Service worker de Cazaofertas.
 * Estrategia:
 *  - Navegación y código (HTML, CSS, JS): network-first para no servir
 *    versiones viejas; si no hay red, responde desde la caché.
 *  - Datos e imágenes: network-first, con respaldo en caché.
 *  - Tipografías e iconos: cache-first (cambian poco).
 * El precache tolera archivos que todavía no existan: se guardan los que
 * respondan 200 y el resto se reintenta la próxima vez que se abra la app.
 */

const VERSION = 'cazaofertas-v1'; // el deploy de Pages la reemplaza por el SHA del commit
const CACHE = 'cazaofertas-' + VERSION;

const SHELL = [
  './',
  'index.html',
  'legal.html',
  'manifest.json',
  'css/fuentes.css',
  'css/base.css',
  'css/componentes.css',
  'css/responsive.css',
  'css/ajustes.css',
  'fonts/dm-sans-latin.woff2',
  'fonts/dm-sans-latin-ext.woff2',
  'fonts/outfit-latin.woff2',
  'fonts/outfit-latin-ext.woff2',
  // Módulo de entrada (index.html) y lo que importa, en el mismo orden.
  'js/main.mjs',
  'js/dominio/validacion.js',
  'js/dominio/tiendas.js',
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
  'js/auth.js',
  'js/notificaciones.js',
  'js/capacidades.js',
  'js/nube.js',
  'js/api.js',
  'js/config.js',
  'js/pwa.js',
  'js/app/contexto.js',
  'js/app/inicio.js',
  'js/app/listas.js',
  'js/app/ficha.js',
  'js/app/acceso.js',
  'js/app/reporte.js',
  'js/app/ajustes.js',
  'js/app.js',
  'datos/ofertas.json',
  'datos/historial.json',
  'assets/icono.svg',
  'assets/icono-192.png',
  'assets/icono-512.png',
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

  // La API y cualquier petición autenticada nunca se cachean: podrían servir
  // datos de otra sesión en un dispositivo compartido.
  if (url.pathname.startsWith('/api/') || peticion.headers.has('authorization')) return;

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

  // Código y estilos: red primero para que una actualización se vea al instante.
  if (peticion.destination === 'script' || peticion.destination === 'style') {
    evento.respondWith(redPrimero(peticion));
    return;
  }

  // Los datos cambian seguido (ofertas reales): siempre red, caché de respaldo.
  if (url.pathname.indexOf('/datos/') !== -1) {
    evento.respondWith(redPrimero(peticion));
    return;
  }

  // Tipografías, iconos y demás: caché primero.
  evento.respondWith(cachePrimero(peticion));
});

// Aviso de precio (js/notificaciones.js usa registration.showNotification):
// al tocarlo se enfoca la pestaña de la web o se abre una nueva. Solo abre el
// alcance del propio service worker, nunca una URL que venga en el aviso.
self.addEventListener('notificationclick', (evento) => {
  evento.notification.close();
  const inicio = self.registration.scope;
  evento.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((ventanas) => {
      const abierta = ventanas.find((ventana) => ventana.url.startsWith(inicio) && 'focus' in ventana);
      if (abierta) return abierta.focus();
      return self.clients.openWindow ? self.clients.openWindow(inicio) : undefined;
    })
  );
});
