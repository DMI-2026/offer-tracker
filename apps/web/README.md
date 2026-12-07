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
- `js/app/inicio.js`: carga de ofertas, búsqueda y tarjetas (scroll infinito
  sin repetir).
- `js/app/listas.js`: Guardados, alertas, cuenta y navegación.
- `js/app/ficha.js`: detalle de producto.
- `js/app/acceso.js`: login/registro.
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
