# Integraciones externas · app web (apps/web/docs/03-integraciones.md)

La app web de Cazaofertas no guarda llaves ni secretos: las tres integraciones
son recursos públicos que se cargan desde CDN o se consumen por HTTPS.

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| IW-01 | Imágenes de producto desde Unsplash con `?auto=format&fit=crop&w=…&q=80` | Alojar las fotos en el repositorio | El repositorio se mantiene liviano y Unsplash entrega el formato y tamaño que pide el navegador |
| IW-02 | Tipografías Space Grotesk y Archivo desde Google Fonts con `display=swap` | Fuentes locales en `assets/fonts/` | `swap` evita el texto invisible; el sistema tipográfico queda igual en todos los equipos |
| IW-03 | Animaciones con GSAP 3.12.5 desde jsDelivr, con versión fija | Animaciones propias con CSS y `requestAnimationFrame` | GSAP resuelve la coreografía (carrusel, ficha, avisos) sin pelear con el ciclo de vida de cada vista |
| IW-04 | Si un CDN falla, la app sigue usable sin animación ni tipografía de marca | Bloquear el arranque hasta cargar todo | El contenido y la comparación de precios son lo importante; la decoración es opcional |

## Unsplash

- **Qué se pide:** una foto por producto, recortada a 4:3.
- **Datos que viajan:** solo la URL de la imagen; no se envía nada del usuario.
- **Credenciales:** ninguna; se usan URLs públicas.
- **Si falla:** `js/componentes.js` cambia la imagen por un fondo arena con el
  icono de la app (`onerror`), así la tarjeta no queda rota.
- **Límite y costo:** plan gratuito con `rate limit` por IP; suficiente para la
  demostración. No se usa la API de búsqueda, solo el CDN de imágenes.
- **Cómo se prueba:** DevTools → Network, filtrar `images.unsplash.com` y
  revisar `200`; luego bloquear el dominio y confirmar el fondo de respaldo.

## Google Fonts

- **Qué se pide:** `Space Grotesk` (400–700) para texto y `Archivo`
  (600–900) para títulos y precios.
- **Datos que viajan:** la IP del visitante y el `User-Agent` (los recibe
  Google al servir la hoja de estilos); no se envía información del usuario.
- **Credenciales:** ninguna.
- **Si falla:** el navegador cae a la pila del sistema definida en
  `--texto` / `--titulo`; no se rompe el diseño, solo cambia la letra.
- **Costo:** gratuito.
- **Cómo se prueba:** DevTools → Network, `fonts.googleapis.com` y
  `fonts.gstatic.com` en `200`; con `preconnect` el intercambio empieza antes.

## GSAP

- **Qué se pide:** `gsap.min.js` 3.12.5 desde
  `https://cdn.jsdelivr.net/npm/gsap@3.12.5/dist/gsap.min.js`.
- **Datos que viajan:** ninguno del usuario; es una descarga del archivo.
- **Credenciales:** ninguna. La versión va fija para que una actualización del
  CDN no cambie el comportamiento entre demos.
- **Si falla:** `app.js` comprueba `window.gsap` antes de animar; si no existe o
  el usuario tiene `prefers-reduced-motion`, todo se muestra sin transición.
- **Costo:** gratuito (licencia estándar de GSAP para uso no comercial).
- **Cómo se prueba:** DevTools → Console sin errores y con
  `window.gsap.version` igual a `3.12.5`; con `?quieto` en la URL se omiten las
  animaciones para revisar la app sin movimiento.

## Orden de carga

```html
<script src="https://cdn.jsdelivr.net/npm/gsap@3.12.5/dist/gsap.min.js"></script>
<script src="js/iconos.js"></script>
<script src="js/datos.js"></script>
<script src="js/util.js"></script>
<script src="js/estado.js"></script>
<script src="js/filtros.js"></script>
<script src="js/cuentas.js"></script>
<script src="js/componentes.js"></script>
<script src="js/producto.js"></script>
<script src="js/navegacion.js"></script>
<script src="js/app.js"></script>
```

`iconos.js` y `datos.js` van antes que el resto porque los módulos de interfaz
los usan al pintar; `pwa.js` se registra al final, en el evento `load`.

## Privacidad

Ninguna de las tres integraciones recibe datos personales del usuario. Las
imágenes y las fuentes se piden por HTTPS y no se adjuntan cookies propias.
