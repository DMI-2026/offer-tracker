# Smoke test manual (apps/web/docs/smoke.md)

Cinco pasos para confirmar que la app web funciona antes de aprobar un PR.
Se hacen en orden, en `http://localhost:8095` (ver `despliegue.md`), con la
consola de DevTools abierta.

| # | Paso | Resultado esperado |
| --- | --- | --- |
| 1 | Abrir `http://localhost:8095` y recargar una vez | La página carga sin recursos en rojo en Network; en Console no hay errores y en Application → Service Workers `sw.js` aparece como *activated*. |
| 2 | Escribir `audifonos` en el buscador | Las tarjetas se filtran sin recargar; cada una muestra la tienda, el precio más bajo y el ahorro; los acentos no afectan la búsqueda. |
| 3 | Abrir la ficha de un producto y presionar `Tab` varias veces | El foco se mueve solo dentro de la ficha (botón cerrar, historial, acciones) y vuelve a la tarjeta al cerrarla con `Escape`. |
| 4 | Guardar un producto en favoritos y recargar | El favorito sigue marcado; el contador y el perfil lo reflejan después de la recarga. |
| 5 | DevTools → Network → `Offline`, y recargar | La app abre desde la caché del service worker con los últimos datos; las imágenes caen al fondo de respaldo con el icono, sin tarjetas rotas. |

## Si algo falla

- **Paso 1:** revisar que se sirva por HTTP y no `file://`; `localhost` es
  contexto seguro, una IP de la red local con `http` no lo es.
- **Paso 2:** confirmar que `componentes.js` y `datos.js` cargaron antes que
  `app.js` (orden de `<script>` en `index.html`).
- **Paso 3:** si el foco se escapa, verificar que la trampa de `producto.js`
  quedó enganchada al panel de la ficha.
- **Paso 4:** revisar la clave `cazaofertas.v1` en Application → Local Storage.
- **Paso 5:** volver a *Online*, recargar y esperar a que el service worker
  termine de precachear el shell.

## Registro

| Fecha | Responsable | Resultado |
| --- | --- | --- |
| — | — | Pendiente de la primera corrida en la demo |
