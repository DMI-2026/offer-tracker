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

## Orden de carga

```html
<script src="js/config.js"></script>
<script src="js/iconos.js"></script>
<script src="js/datos.js"></script>
<script src="js/util.js"></script>
<script src="js/estado.js"></script>
<script src="js/filtros.js"></script>
<script src="js/cuentas.js"></script>
<script src="js/componentes.js"></script>
<script src="js/producto.js"></script>
<script src="js/navegacion.js"></script>
<script src="js/ofertas.js"></script>
<script src="js/auth.js"></script>
<script src="js/notificaciones.js"></script>
<script src="js/api.js"></script>
<script src="js/app/contexto.js"></script>
<script src="js/app/inicio.js"></script>
<script src="js/app/listas.js"></script>
<script src="js/app/ficha.js"></script>
<script src="js/app/acceso.js"></script>
<script src="js/app.js"></script>
```

`iconos.js` y `datos.js` van antes que el resto porque los módulos de interfaz
los usan al pintar; `pwa.js` se registra al final, en el evento `load`.

## Privacidad

Ninguna de las tres integraciones recibe datos personales del usuario. Las
imágenes y las fuentes se piden por HTTPS y no se adjuntan cookies propias.

## Legal: ofertas de Promodescuentos

- El endpoint que usa el proyecto es `https://www.promodescuentos.com/rss/todas`;
  su `robots.txt` permite el sitio y el RSS (no se usan `/rest-api/`, `/search`
  ni rutas internas).
- Los términos de Promodescuentos indican que **no se permite reproducir su
  contenido en otros sitios sin autorización previa**. Por eso la app:
  - muestra miniaturas del feed mediante un proxy de imágenes y no las aloja (`CAZA_MOSTRAR_IMAGENES_FEED = true`);
  - muestra atribución y enlace a la publicación original;
  - no se monetiza ni se presenta como tienda.
- Para un uso público, comercial o de producción se debe pedir autorización a
  Promodescuentos o usar su API/afiliados oficiales. Esto no es asesoría legal.
