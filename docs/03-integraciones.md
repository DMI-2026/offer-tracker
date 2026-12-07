# INTEGRACIONES (docs/03-integraciones.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| I-01 | Ningún secreto vive en el repositorio; la configuración de Firebase de la app sí se versiona | Secretos en un archivo versionado | Lo que ya se subió sigue expuesto aunque se borre |
| I-02 | Los precios se piden desde el backend, nunca desde la app | La app llamando directo a cada tienda | La llave de la fuente queda en el servidor y se puede cachear |
| I-03 | Todo dato externo se cachea 6 horas | Sin caché | Evita agotar el límite gratuito y responde aunque la fuente falle |
| I-04 | Firebase `offer-tracker-10c` maneja sesión, perfiles y ofertas compartidas | Guardar sesión y datos sensibles solo en el dispositivo | Auth recuerda la sesión y las reglas de Firestore aplican permisos por identidad |
| I-05 | Cloud Firestore y Firebase Storage concentran la persistencia en la nube de v1; la API guarda sus alertas en la misma colección `alertas` de Firestore con `ALERTAS_DB=firestore` (memoria o `ALERTAS_JSON` solo en desarrollo) | Mantener una instancia separada de PostgreSQL sin datos conectados | Un solo proyecto Firebase unifica identidad (`uid`), reglas de mínimo privilegio y almacenamiento de fotos (D-10) |

## Familias y orden en el roadmap

| Orden | Familia | Integración | Para qué | Fase del SOW |
| --- | --- | --- | --- | --- |
| 1 | Autenticación | Firebase Auth | Iniciar sesión sin guardar contraseñas | Fase 3 |
| 2 | Datos de precios | RSS de Promodescuentos / API agregadora | Ofertas por producto y por tienda con atribución (D-09) | Fase 1 |
| 3 | Notificaciones | Notificaciones locales (P3) y FCM planeado | Recordatorios en el dispositivo y aviso de bajada de precio | Fase 2 |
| 4 | Base de datos en la nube | Cloud Firestore (`offer-tracker-10c`) | Persistir perfiles, ofertas, reportes, alertas y favoritos por `uid` (D-10) | Fases 1 a 3 |
| 5 | Almacenamiento de archivos | Firebase Storage (`offer-tracker-10c`) | Guardar fotos comprimidas de reportes (`fotos/{uid}/{id}`) restringidas al dueño | Fase 2 |

### Firebase Auth, Firestore y Storage
- Datos que viajan: correo y nombre del perfil (`usuarios/{uid}`); ofertas compartidas (`ofertas/{id}`); reportes con tienda, precio, zona y ruta de foto (`reportes/{id}` y `fotos/{uid}/{id}`); alertas (`alertas/{id}`) y favoritos (`favoritos/{id}`).
- Configuración pública: `firebase_options.dart` y `google-services.json` se versionan; ninguna llave de servicio se guarda en el repositorio. En el backend, `POST /api/alertas` guarda en Firestore mediante `src/db/alertasRepositorio.js` con la cuenta de servicio (`FIREBASE_SERVICE_ACCOUNT_FILE` o `FIREBASE_SERVICE_ACCOUNT_JSON`, fuera del repositorio) y el mismo documento que la app (M-07).
- Si falla: la app traduce los códigos de Firebase a mensajes entendibles, conserva la caché de la última búsqueda y permite reintentar.
- Permisos: una persona autenticada lee ofertas; solo un UID activo en `editores/{uid}` escribe ofertas; cada usuario administra únicamente sus propios reportes, alertas, favoritos y fotos.
- Cómo se prueba: pruebas de errores, validaciones, puerta de sesión y emulador de reglas (`rules-tests/`), más las pruebas de la API en `apps/api/test/`.

### Estado de las integraciones (28 nov)
- **Fuente de la demo (D-09):** la web publicada y el cron usan el RSS público de Promodescuentos (`scripts/actualizar-ofertas.mjs`), guardan `apps/web/datos/ofertas.json` y muestran la atribución con enlace a la publicación original. La API puede consumir el mismo feed con `PRECIOS_PROVEEDOR=promodescuentos`; el agregador contratado de I-02/I-03 sigue siendo el plan de producción.
- **F3 proveedor de precios:** implementado en `apps/api/src/servicios/proveedorPreciosServicio.js` con dos modos. `promodescuentos` (el del servidor) lee `ofertas.json` (`OFERTAS_JSON`). `generico` consulta `PRECIOS_API_URL` con `PRECIOS_API_KEY`, `PRECIOS_TIMEOUT_MS` y `PRECIOS_CACHE_TTL_MS`; hoy no hay ninguna URL configurada (ni en el servidor ni en el repositorio): queda para desarrollo y para el agregador futuro de I-02/I-03. Variables en `apps/api/.env.example`.
- **S4 Firebase Admin:** `apps/api/src/servicios/autenticacionServicio.js` verifica `verifyIdToken` con la cuenta de servicio de `FIREBASE_SERVICE_ACCOUNT_FILE` o `FIREBASE_SERVICE_ACCOUNT_JSON` (fuera del repo). Sin token, las rutas de alertas responden 401.
- **FCM (push por bajada de precio):** **pendiente de credenciales y servidor**. La notificación local (P3) ya cubre el mínimo del enunciado. Para activar push hace falta: proyecto FCM con `google-services.json` actualizado, dependencia `firebase_messaging`, permiso `POST_NOTIFICATIONS`, token de dispositivo guardado por usuario y un disparador en la nube que envíe el evento. No se versiona ninguna credencial.

## Detalle por integración

### API de precios
- Datos que viajan: nombre del producto buscado y lista de ofertas (tienda, precio, moneda, fecha).
- Fuente de la demo: RSS de Promodescuentos con el `User-Agent` del proyecto (`Cazaofertas/1.0` + repositorio); la web no aloja imágenes, usa el proxy `images.weserv.nl`. Para producción: autorización por escrito o API/afiliados oficiales (D-09).
- Credenciales: llave en variable de entorno del backend (`.env`, nunca en el repo).
- Si falla: no se sirve ninguna copia vencida. En producción (`NODE_ENV=production`), si falta o está dañado `ofertas.json` (o el proveedor `generico` no está configurado o no responde), `GET /api/productos` responde 503 `SIN_DATOS` y la web y la app lo muestran como «búsqueda no disponible». Fuera de producción se usa el catálogo de ejemplo, siempre con `fuente: "catalogo-simulado"` y un `aviso`. `PRECIOS_CACHE_TTL_MS` (5 min) solo evita repetir la misma consulta al proveedor `generico` mientras responde bien; `ofertas.json` e `historial.json` se releen cuando cambia su fecha de modificación.
- Límite y costo: plan gratuito con tope mensual de peticiones; se mide el consumo en el panel de la API.
- Cómo se prueba: prueba del backend con una respuesta simulada y una prueba manual documentada en el PR.

### Firebase Auth
- Datos que viajan: correo, nombre y token de sesión.
- Credenciales: `google-services.json` / `firebase_options.dart` versionados (solo identifican el proyecto); la llave de servicio de administrador nunca se sube.
- Si falla: la app deja continuar en modo invitado (solo buscar) sin guardar favoritos ni alertas.

### Firebase Cloud Messaging
- Datos que viajan: token del dispositivo y el texto del aviso.
- Si falla: la alerta queda guardada en la base y se muestra en la lista al abrir la app (R-03).
