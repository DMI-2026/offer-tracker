# INTEGRACIONES (docs/03-integraciones.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| I-01 | Ningún secreto vive en el repositorio; la configuración de Firebase de la app sí se versiona | Secretos en un archivo versionado | Lo que ya se subió sigue expuesto aunque se borre |
| I-02 | Los precios se piden desde el backend, nunca desde la app | La app llamando directo a cada tienda | La llave de la fuente queda en el servidor y se puede cachear |
| I-03 | Todo dato externo se cachea 6 horas. Actualizada (2026-12-07): no hay caché de 6 horas. El cron de GitHub Actions baja el RSS cada 30 minutos y publica `ofertas.json` e `historial.json` con la web; el servidor los descarga cada 30 minutos (timer de systemd) y la API los vuelve a leer cuando cambia su fecha de modificación. Solo el proveedor `generico` (sin usar hoy) tiene una caché en memoria de 5 minutos (`PRECIOS_CACHE_TTL_MS`) | Sin caché | Evita agotar el límite gratuito y responde aunque la fuente falle: si el RSS falla, se sirven los últimos archivos publicados |
| I-04 | Firebase `offer-tracker-10c` maneja sesión, perfiles y ofertas compartidas | Guardar sesión y datos sensibles solo en el dispositivo | Auth recuerda la sesión y las reglas de Firestore aplican permisos por identidad |
| I-05 | Cloud Firestore concentra la persistencia en la nube de v1 (sin Firebase Storage, D-13; la foto del reporte vive en la colección `fotos` de Firestore, D-17); la API guarda sus alertas en la misma colección `alertas` de Firestore con `ALERTAS_DB=firestore` (memoria o `ALERTAS_JSON` solo en desarrollo) | Mantener una instancia separada de PostgreSQL sin datos conectados | Un solo proyecto Firebase unifica identidad (`uid`), reglas de mínimo privilegio y datos de la app (D-10) |
| I-06 | Los avisos push los envía la API con firebase-admin y la cuenta de servicio `cazaofertas-api` (rol *Firebase Cloud Messaging API Admin*); el token del teléfono vive en `dispositivos/{uid}` y solo lo leen su dueño y la API (2026-12-07) | Cloud Functions con un disparador de Firestore, o enviar desde la app | Functions pide el plan Blaze; la app no puede guardar una credencial para enviar. La API ya tiene la cuenta de servicio como archivo de solo lectura (D-11) |

## Familias y orden en el roadmap

| Orden | Familia | Integración | Para qué | Fase del SOW |
| --- | --- | --- | --- | --- |
| 1 | Autenticación | Firebase Auth | Iniciar sesión sin guardar contraseñas | Fase 3 |
| 2 | Datos de precios | RSS de Promodescuentos / API agregadora | Ofertas por producto y por tienda con atribución (D-09) | Fase 1 |
| 3 | Notificaciones | Notificaciones locales (P3) y Firebase Cloud Messaging | Recordatorio diario en el dispositivo y aviso push cuando una oferta llega al precio objetivo de una alerta | Fase 2 |
| 4 | Base de datos en la nube | Cloud Firestore (`offer-tracker-10c`) | Persistir perfiles, ofertas, reportes, alertas y favoritos por `uid` (D-10) | Fases 1 a 3 |

### Firebase Auth y Firestore
- Datos que viajan: correo y nombre del perfil (`usuarios/{uid}`); ofertas compartidas (`ofertas/{id}`); reportes con tienda, precio, zona y ubicación aproximada (`reportes/{id}`, con `con_foto` si llevan foto); la foto opcional, reducida a un JPEG de a lo más 300 000 bytes, viaja como base64 a `fotos/{reporteId}` y solo su dueño la lee (D-17, sin Firebase Storage); alertas (`alertas/{id}`) y favoritos (`favoritos/{id}`).
- Configuración pública: `firebase_options.dart` y `google-services.json` se versionan; ninguna llave de servicio se guarda en el repositorio. En el backend, `POST /api/alertas` guarda en Firestore mediante `src/db/alertasRepositorio.js` con la cuenta de servicio (`FIREBASE_SERVICE_ACCOUNT_FILE` o `FIREBASE_SERVICE_ACCOUNT_JSON`, fuera del repositorio) y el mismo documento que la app (M-07).
- Si falla: la app traduce los códigos de Firebase a mensajes entendibles, conserva la caché de la última búsqueda y permite reintentar.
- Permisos: una persona autenticada lee ofertas; solo un UID activo en `editores/{uid}` escribe ofertas; cada usuario administra únicamente sus propios reportes, alertas y favoritos.
- Cómo se prueba: pruebas de errores, validaciones, puerta de sesión y emulador de reglas (`rules-tests/`), más las pruebas de la API en `apps/api/test/`.

### Estado de las integraciones (7 dic)
- **Ofertas en la app (2026-12-09):** la interfaz de la web del APK baja `https://dmi-2026.github.io/offer-tracker/datos/ofertas.json` y `historial.json` (los mismos que lee la web y descarga el servidor) al abrir, con tiempo máximo de 8 s y tope de 3 MB; abre con el respaldo de `assets/datos/` y se actualiza al llegar. Sin red conserva el respaldo. Antes solo leía el respaldo y las ofertas quedaban fijas a la fecha de compilación.
- **Fuente de la demo (D-09, ampliada en D-18 el 2026-12-09):** la web publicada y el cron usan 20 feeds RSS públicos de Promodescuentos (`todas`, `nuevas`, `hot` y 17 categorías; cada uno trae solo 30 ofertas) combinados por `scripts/actualizar-ofertas.mjs`, unas 390 ofertas de hasta 14 días, guardan `apps/web/datos/ofertas.json` y muestran la atribución con enlace a la publicación original. La API puede consumir el mismo feed con `PRECIOS_PROVEEDOR=promodescuentos`; el agregador contratado de I-02/I-03 sigue siendo el plan de producción.
- **F3 proveedor de precios:** implementado en `apps/api/src/servicios/proveedorPreciosServicio.js` con dos modos. `promodescuentos` (el del servidor) lee `ofertas.json` (`OFERTAS_JSON`). `generico` consulta `PRECIOS_API_URL` con `PRECIOS_API_KEY`, `PRECIOS_TIMEOUT_MS` y `PRECIOS_CACHE_TTL_MS`; hoy no hay ninguna URL configurada (ni en el servidor ni en el repositorio): queda para desarrollo y para el agregador futuro de I-02/I-03. Variables en `apps/api/.env.example`.
- **S4 Firebase Admin:** `apps/api/src/servicios/autenticacionServicio.js` verifica `verifyIdToken` con la cuenta de servicio de `FIREBASE_SERVICE_ACCOUNT_FILE` o `FIREBASE_SERVICE_ACCOUNT_JSON` (fuera del repo). Sin token, las rutas de alertas responden 401.
- **FCM (push por bajada de precio, 2026-12-07):** activo. La app (`firebase_messaging`, `lib/notificaciones/servicio_avisos_push.dart`) guarda el token en `dispositivos/{uid}` y la API (`src/servicios/avisosServicio.js`) envía los avisos cada 30 minutos con la cuenta de servicio `cazaofertas-api` (rol *Firebase Cloud Messaging API Admin*). Detalle en «Firebase Cloud Messaging». No se versiona ninguna credencial.

## Detalle por integración

### API de precios
- Datos que viajan: nombre del producto buscado y lista de ofertas (tienda, precio, moneda, fecha).
- Fuente de la demo: RSS de Promodescuentos con el `User-Agent` del proyecto (`Cazaofertas/1.0` + repositorio); la web no aloja imágenes, usa el proxy `images.weserv.nl`. Para producción: autorización por escrito o API/afiliados oficiales (D-09).
- Credenciales: llave en variable de entorno del backend (`.env`, nunca en el repo).
- Si falla: no se sirve ninguna copia vencida. En producción (`NODE_ENV=production`), si falta o está dañado `ofertas.json` (o el proveedor `generico` no está configurado o no responde), `GET /api/productos` responde 503 `SIN_DATOS` y la app lo explica («El servicio todavía no tiene precios para mostrar»). La web no consulta esta ruta: lee `datos/ofertas.json` (D-14). Fuera de producción se usa el catálogo de ejemplo, siempre con `fuente: "catalogo-simulado"` y un `aviso`. `PRECIOS_CACHE_TTL_MS` (5 min) solo evita repetir la misma consulta al proveedor `generico` mientras responde bien; `ofertas.json` e `historial.json` se releen cuando cambia su fecha de modificación.
- Límite y costo: plan gratuito con tope mensual de peticiones; se mide el consumo en el panel de la API.
- Cómo se prueba: prueba del backend con una respuesta simulada y una prueba manual documentada en el PR.

### Firebase Auth
- Datos que viajan: correo, nombre y token de sesión.
- Credenciales: `google-services.json` / `firebase_options.dart` versionados (solo identifican el proyecto); la llave de servicio de administrador nunca se sube.
- Si falla: la app no tiene modo invitado; se queda en la pantalla de acceso con el error traducido (C-08) y permite reintentar. La web sí funciona sin sesión: ver y buscar ofertas, y guardados y alertas locales del navegador; solo la vista Perfil pide iniciar sesión.
- En la web: con `CAZA_API_URL` configurada (la publicada, D-11) el registro, el inicio de sesión, la recuperación, la verificación y el cierre pasan por `/api/auth/*` de la API; solo la renovación del token va directo a `securetoken.googleapis.com`.

### Firebase Cloud Messaging
- Plataformas: solo Android. La app no tiene configuración de Firebase para iOS (`firebase_options.dart` solo define Android), así que en iOS no hay avisos push; la web solo avisa con la página abierta (notificación del navegador, sin FCM).
- Quién envía: la API en el servidor de Oracle (D-11), con `AVISOS_ALERTAS=1`, cada `AVISOS_INTERVALO_MIN` minutos (30). Usa firebase-admin (`getMessaging().send`) con la misma cuenta de servicio `cazaofertas-api`, que tiene el rol *Firebase Cloud Messaging API Admin* además de los de Auth y Firestore. Cuándo avisa: D-15 y A-03.
- Datos que viajan: el token del dispositivo (`dispositivos/{uid}`) y el aviso: título «Bajó de precio: <búsqueda>», cuerpo «<tienda>: $<precio> (tu objetivo: $<objetivo>)», `data.alerta` (ID de la alerta) y `data.enlace` (la oferta, solo si es `https`). Sin correo ni nombre. Android usa el canal `avisos_precio` («Avisos de precio») con prioridad alta.
- En la app: con sesión y el permiso concedido (se pide explicado al crear una alerta o desde Ajustes, nunca al arrancar) obtiene el token, lo guarda y lo actualiza en `onTokenRefresh`; al cerrar sesión o apagar los avisos borra el documento y llama `deleteToken()`. Con la app abierta muestra el aviso como notificación local; al tocar uno abre la pestaña Alertas.
- Si falla: un token que FCM rechaza (`registration-token-not-registered`, `invalid-registration-token`, `invalid-argument`) se borra de `dispositivos/{uid}`; cualquier otro error se registra solo con su código y la corrida sigue con las demás alertas, que se reintentan en la siguiente. Sin credencial o sin `ofertas.json` la corrida se registra como fallida y la API sigue respondiendo. La alerta queda guardada y se ve en la lista al abrir la app (R-03).
- Límite y costo: FCM no cobra; la API manda como máximo 200 avisos y lee como máximo 500 alertas por corrida.
- Cómo se prueba: `apps/api/test/avisosServicio.test.js` (Firestore y messaging falsos), `apps/mobile/test/notificaciones/` (FCM falso) y las reglas de `dispositivos` y `avisos` en el emulador (`rules-tests/`). Ninguna prueba envía a FCM real.
