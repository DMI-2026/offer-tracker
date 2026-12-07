# Smoke test manual (apps/web/docs/smoke.md)

Cinco pasos para confirmar que la app web funciona antes de aprobar un PR.
Se hacen en orden, en `http://localhost:8095` (ver `despliegue.md`), con la
consola de DevTools abierta.

| # | Paso | Resultado esperado |
| --- | --- | --- |
| 1 | Abrir `http://localhost:8095` y recargar una vez | La página carga sin recursos en rojo en Network; en Console no hay errores y en Application → Service Workers `sw.js` aparece como *activated*. |
| 2 | Ver la portada y escribir una palabra de alguna oferta en el buscador | Primero «Cargando ofertas…» y luego solo ofertas reales (ninguna repetida al bajar hasta el final); las tarjetas se filtran sin recargar y los acentos no afectan la búsqueda. Con una palabra que no exista dice «Sin resultados en las ofertas de hoy para «…»» con «Limpiar búsqueda». |
| 3 | Abrir la ficha de un producto y presionar `Tab` varias veces | El foco se mueve solo dentro de la ficha (botón cerrar, historial, acciones) y vuelve a la tarjeta al cerrarla con `Escape`. |
| 4 | Guardar una oferta y recargar | Sigue en Guardados y con el corazón lleno; el contador y la cuenta lo reflejan después de la recarga. Quitarla desde Guardados vacía el corazón de la portada. |
| 5 | DevTools → Network → `Offline`, y recargar | La app abre desde la caché del service worker con los últimos datos; las imágenes caen al fondo de respaldo con el icono, sin tarjetas rotas. |

## Si algo falla

- **Paso 1:** revisar que se sirva por HTTP y no `file://`; `localhost` es
  contexto seguro, una IP de la red local con `http` no lo es.
- **Paso 2:** si se queda en «No pudimos cargar las ofertas de hoy», revisar
  en Network que `datos/ofertas.json` responda 200 y tocar «Reintentar».
- **Paso 3:** si el foco se escapa, verificar que la trampa de `producto.js`
  quedó enganchada al panel de la ficha.
- **Paso 4:** revisar la clave `cazaofertas.v1` en Application → Local Storage.
- **Paso 5:** volver a *Online*, recargar y esperar a que el service worker
  termine de precachear el shell.

## Registro

| Fecha | Responsable | Resultado |
| --- | --- | --- |
| — | — | Pendiente de la primera corrida en la demo |
