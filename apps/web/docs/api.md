# Contratos de datos · apps/web

Todos los montos van en **centavos enteros** con moneda `MXN` (M-01). La
portada lee `datos/ofertas.json`; no consulta la API (D-14). El contrato de la
API está en `apps/api/README.md` y aquí solo se resume lo que la web usa o
podría usar.

## `datos/ofertas.json` (lo que lee la portada)

Lo genera `scripts/actualizar-ofertas.mjs` cada 30 minutos desde el RSS de
Promodescuentos y se publica con la web.

| Campo | Tipo | Notas |
| --- | --- | --- |
| `actualizadoEn` | string ISO 8601 | Cuándo se generó el archivo |
| `fuente`, `fuenteUrl` | string | `Promodescuentos` y su sitio (atribución) |
| `total` | int | Número de ofertas |
| `ofertas` | Oferta[] | Ver abajo |

Cada oferta:

| Campo | Tipo | Notas |
| --- | --- | --- |
| `id` | string | `po-{clave}`; no cambia con la posición en el feed (M-09) |
| `clave` | string | Número de la publicación en Promodescuentos (la llave de `historial.json`) |
| `titulo` | string | Título de la publicación |
| `tienda` | string | Nombre de la tienda (una sola por oferta) |
| `precioCentavos` | int | Mayor que 0 |
| `moneda` | string | `MXN` |
| `imagen` | string | URL `https` del CDN de la fuente, o vacía |
| `enlace` | string | URL `https` de la publicación original |
| `categoria` | string | Categoría del feed |
| `fecha` | string ISO 8601 o `null` | Fecha de publicación |

`js/ofertas.js` valida cada oferta (`validarItemFeed`: textos, precio entero
positivo y enlaces `https`) y `js/app/contexto.js` la convierte en el producto
que pintan las vistas: `id: real-{clave}`, `nombre` (el título), `img` (la
imagen a través de `images.weserv.nl`) y una sola oferta
`{t, precio, envio: 0, sinEnvio: true, hace}`.

## `datos/historial.json`

`{actualizadoEn, series: {<clave>: [{d: "AAAA-MM-DD", p: centavos}]}}`: un
punto por día y por oferta, máximo 60. Nunca se inventan puntos; la ficha
dibuja la gráfica solo con 2 días o más.

## API (`https://cazaofertas.duckdns.org`)

La web publicada usa la API solo para la sesión (`/api/auth/*`, ver
`despliegue.md`). `js/api.js` conserva un cliente de `GET /api/productos?q=`
que la portada ya no usa desde #109; existe solo si `CAZA_API_URL` tiene
valor. La API responde:

- `GET /api/productos?q=` → `{consulta, total, ofertas, fuente, aviso?}`, con
  ofertas `{id, nombre, tienda, precioCentavos, moneda, enlace, actualizadoEn,
  img}` ordenadas de menor a mayor precio (máximo 10 con el proveedor `promodescuentos`). En producción, sin
  `ofertas.json` válido responde 503 `SIN_DATOS`.
- `GET /api/productos/:id/historial` → `{productoId, fuente, historial:
  [{fecha, precioCentavos}], actualizadoEn?}`; `:id` acepta la `clave` o
  `po-{clave}`.

`js/api.js` agrupa las ofertas de la API por `nombre` en productos con
`marca` y `categoria` del catálogo local si coinciden (si no, `API` y
`Otros`), registra las tiendas nuevas y convierte cada oferta en
`{t, precio, envio: 0, sinEnvio: true, hace}`.

## Catálogo de ejemplo

`js/datos.js` guarda las tiendas conocidas y un catálogo de ejemplo con
ofertas inventadas que solo usan las pruebas; la web publicada nunca lo
muestra (D-14). `mock/productos.json` y `mock/historial.json` son ejemplos
viejos de ese formato: ningún código ni prueba los lee.
