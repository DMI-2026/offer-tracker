# Integraciones externas · app web (apps/web/docs/03-integraciones.md)

La app web de Cazaofertas no guarda llaves privadas. Las tipografías y el
código se sirven desde el mismo origen; las imágenes y Firebase Auth usan HTTPS.

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| IW-01 | Imágenes de producto desde Unsplash con `?auto=format&fit=crop&w=…&q=80` | Alojar las fotos en el repositorio | El repositorio se mantiene liviano y Unsplash entrega el formato y tamaño que pide el navegador |
| IW-02 | Tipografías DM Sans y Outfit locales en `fonts/` (OFL) con `font-display: swap` | Google Fonts por CDN | Sin fuga de IP, funciona sin conexión y no depende de un tercero |
| IW-03 | Animaciones con la Web Animations API del navegador (burbujas y entrada de tarjetas) | GSAP desde un CDN | Sin script de terceros, sin riesgo de supply chain y funciona sin conexión |
| IW-04 | Si una imagen falla, se muestra el respaldo local; si el navegador no soporta animaciones, la app sigue usable | Bloquear el arranque hasta cargar todo | El contenido y la comparación de precios son lo importante |

## Unsplash

- **Qué se pide:** la foto del panel de acceso. Desde #109 la portada ya no
  muestra el catálogo de ejemplo (sus fotos de Unsplash solo quedan en
  `js/datos.js` para pruebas).
- **Datos que viajan:** solo la URL de la imagen; no se envía nada del usuario.
- **Credenciales:** ninguna; se usan URLs públicas.
- **Si falla:** `js/componentes.js` cambia la imagen por un fondo arena con el
  icono de la app (`onerror`), así la tarjeta no queda rota.
- **Límite y costo:** plan gratuito con `rate limit` por IP; suficiente para la
  demostración. No se usa la API de búsqueda, solo el CDN de imágenes.
- **Cómo se prueba:** DevTools → Network, filtrar `images.unsplash.com` y
  revisar `200`; luego bloquear el dominio y confirmar el fondo de respaldo.

## Tipografías locales

- **Qué se pide:** `fonts/dm-sans-*.woff2` y `fonts/outfit-*.woff2` desde el
  mismo origen (`css/fuentes.css`).
- **Datos que viajan:** ninguno a terceros.
- **Credenciales:** ninguna. Licencia SIL Open Font License.
- **Si falla:** el navegador usa la pila del sistema definida en `--ui` /
  `--display`; el diseño no se rompe.
- **Cómo se prueba:** DevTools → Network, archivos `.woff2` en `200`; sin
  peticiones a `fonts.googleapis.com`.

## Animaciones

- **Qué se usa:** Web Animations API (`Element.animate`), sin librerías.
- **Movimiento reducido:** si el sistema pide `prefers-reduced-motion`, las
  animaciones se omiten.
- **Cómo se prueba:** abrir una tarjeta y ver la burbuja y la entrada de la
  ficha; no debe haber errores de consola.

## Proxy de imágenes (images.weserv.nl)

- **Qué se pide:** las miniaturas de las ofertas. `js/ofertas.js`
  (`imagenProxy`) arma `https://images.weserv.nl/?url=<imagen del feed>`; el
  proxy las descarga del CDN de Promodescuentos y la web no las aloja. Solo
  con `CAZA_MOSTRAR_IMAGENES_FEED = true` y si la URL es `https`.
- **Datos que viajan:** la URL de la imagen; el proxy ve la IP del visitante
  (lo declara `legal.html`).
- **Si falla:** el mismo respaldo con el ícono de la app.

## API y Firebase Auth

- **Qué se pide:** con `CAZA_API_URL` (en la web publicada,
  `https://cazaofertas.duckdns.org`, D-11), registro, inicio de sesión,
  recuperación, verificación, perfil y cierre van a `/api/auth/*`. La
  renovación del token va directo a `securetoken.googleapis.com`. Sin
  `CAZA_API_URL`, todo va directo a Firebase Auth por REST.
- **Datos que viajan:** correo, nombre y contraseña (solo al registrar o
  entrar) y el token de sesión, siempre por HTTPS.
- **No se pide:** `/api/productos`. La portada lee `datos/ofertas.json`
  (D-14); ver `api.md`.

## Orden de carga

```html
<script type="module" src="js/main.mjs"></script>
```

Es la única etiqueta `<script>` de `index.html` (C-13). `js/main.mjs` importa
los módulos en este orden: `dominio/validacion.js`, `dominio/tiendas.js`,
`config.js`, `iconos.js`, `datos.js`, `util.js`, `ofertas.js`, `estado.js`,
`filtros.js`, `cuentas.js`, `componentes.js`, `producto.js`,
`navegacion.js`, `auth.js`, `notificaciones.js`, `api.js`, `app/contexto.js`,
`app/inicio.js`, `app/listas.js`, `app/ficha.js`, `app/acceso.js`, `app.js` y
`pwa.js`. Los módulos siguen siendo UMD/globales para probarse con
`node --test`; `pwa.js` registra el service worker en el evento `load`.

## Privacidad

Unsplash, las tipografías y las animaciones no reciben datos personales del
usuario. El proxy de imágenes ve la IP de quien abre la página; la API y
Firebase Auth reciben el correo y el token solo para la sesión. Todo va por
HTTPS y no se adjuntan cookies propias.

## Legal: ofertas de Promodescuentos

- Los endpoints que usa el proyecto son 20 feeds `https://www.promodescuentos.com/rss/…`
  (`todas`, `nuevas`, `hot` y `grupo/<categoría>`, D-18), pedidos de uno en uno
  con una pausa de 1.5 s cada 30 minutos; su `robots.txt` permite el sitio y el
  RSS (no se usan `/rest-api/`, `/search` ni rutas internas).
- Los términos de Promodescuentos indican que **no se permite reproducir su
  contenido en otros sitios sin autorización previa**. Por eso la app:
  - muestra miniaturas del feed mediante un proxy de imágenes y no las aloja (`CAZA_MOSTRAR_IMAGENES_FEED = true`);
  - muestra atribución y enlace a la publicación original;
  - no se monetiza ni se presenta como tienda.
- Para un uso público, comercial o de producción se debe pedir autorización a
  Promodescuentos o usar su API/afiliados oficiales. Esto no es asesoría legal.
