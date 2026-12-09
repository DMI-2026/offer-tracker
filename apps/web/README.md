# Cazaofertas · web

App estática (HTML, CSS y JavaScript nativo) sin paso de compilación.
Muestra las mejores ofertas del día en México desde `datos/ofertas.json`
(RSS de Promodescuentos); cada oferta es de una sola tienda y abre su
publicación original.

## Qué hace y qué no (#109)

- Solo muestra ofertas reales. Mientras llega `datos/ofertas.json` dice
  «Cargando ofertas…»; si falla, muestra el error con «Reintentar». El
  catálogo de ejemplo (`js/datos.js`) ya no se muestra: solo lo usan las
  pruebas.
- Filtro por categoría (#122): sobre la lista de ofertas hay una fila de chips
  con «Todas» y las categorías de las ofertas cargadas, de más a menos
  ofertas (la categoría vacía cuenta como «Otros»), cada una con su conteo. Son
  botones con `aria-pressed`; la fila se desplaza en horizontal. El filtro se
  combina con la búsqueda por texto y con el de tienda, reinicia el scroll
  infinito al cambiar, y «Todas» quita solo la categoría. La cabecera muestra
  «N de M ofertas» y, si no hay resultados, un mensaje con la categoría y la
  búsqueda y el botón «Quitar filtros». No cambia `datos/ofertas.json` ni la
  API.
- Guardados y alertas se quedan en este navegador (`localStorage`). Cada
  oferta se identifica por su clave de Promodescuentos (`real-{clave}`), que
  no cambia entre actualizaciones; los guardados con el id viejo
  (`real-rN-clave`) se migran solos al abrir la web.
- Las alertas se revisan con las ofertas de hoy solo mientras la página está
  abierta y se avisan con una notificación del navegador (por el service
  worker, así funciona en Chrome Android). Los avisos al celular con la app
  cerrada son de la app Android.
- La cuenta es la misma de la app: iniciar sesión no sube los guardados ni las
  alertas de la web.
- Reportes de precio (desde la ficha). Con sesión se guardan en Firestore
  (`reportes/{id}`, solo el dueño los ve) con id de ranura `{uid}_N` (N de 0 a
  99, la primera libre; tope de 100 reportes por usuario, como exigen las
  reglas de Firestore). Sin sesión o sin red quedan en este navegador y, al
  tocar «Subir» en Cuenta, reciben una ranura libre y cambian de id. La foto
  (opcional) se reduce a 1024 px y a un JPEG de máximo 300 000 bytes (calidad
  0.6, luego 0.5 y 0.4; si no cabe se rechaza), y con sesión se sube a
  `fotos/{id}` (`uid`, `datos` en base64, `tipo`, `creado`); el reporte lleva
  `con_foto: true`. Si la foto falla, el reporte se conserva sin ella. Sin
  sesión la foto queda en este navegador solo si cabe en su almacenamiento. En
  Cuenta, «Mis reportes» ofrece «Ver foto» y «Borrar» (borra también
  `fotos/{id}`).
- Cuando se publica una versión nueva aparece «Hay una versión nueva» con el
  botón «Actualizar»; la página nunca se recarga sola.

## Estructura

- `index.html`: pantalla y puntos de montaje.
- `legal.html`: aviso legal y privacidad.
- `accion.html`: página para los enlaces de correo de Firebase (lista por si
  se desbloquean las plantillas, D-12).
- `css/`: fuentes, base, componentes, responsive y ajustes.
- `js/main.mjs`: único `<script>` de `index.html`; importa los módulos en
  orden (C-13).
- `js/dominio/`: validación compartida con la API (C-12) y tiendas.
- `js/`: dominio puro (`util`, `estado`, `filtros`, `cuentas`), servicios
  (`auth`, `ofertas`, `api`, `notificaciones`, `pwa`) y UI (`app/`).
- `js/app/contexto.js`: estado y helpers compartidos.
- `js/app/inicio.js`: carga de ofertas, búsqueda, chips de categoría y
  tarjetas (scroll infinito sin repetir).
- `js/app/listas.js`: Guardados, alertas, cuenta y navegación.
- `js/app/ficha.js`: detalle de producto.
- `js/app/acceso.js`: login/registro.
- `js/app/reporte.js`: reportes de precio (ranuras `{uid}_N`, foto en la nube,
  sincronización, borrado y «Ver foto»); `js/app/ajustes.js`: la tarjeta de
  Cuenta con «Mis reportes».
- `js/nube.js`: cliente REST de Firestore (listar, leer, guardar y borrar);
  `js/capacidades.js`: foto reducida, ubicación y lector de códigos.
- `js/app.js`: arranque y cableado de eventos.
- `sw.js`: caché y modo sin conexión.
- `tests/`: pruebas con `node --test`.

## Desarrollo

```bash
cd apps/web
python3 -m http.server 8095
```

Abre `http://localhost:8095`. No requiere dependencias.

## Pruebas

```bash
node --test
```

## Documentación

- `docs/04-arquitectura.md`: capas y flujos.
- `docs/despliegue.md`: publicación y configuración de Firebase.
- `docs/03-integraciones.md`: imágenes, proxy, API, tipografías y legal.
- `docs/api.md`: formato de `ofertas.json`, `historial.json` y de la API.
- `docs/smoke.md`: recorrido manual antes de aprobar un PR.
- `../../SECURITY.md`: controles y configuración externa.
