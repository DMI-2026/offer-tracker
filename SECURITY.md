# Seguridad de Cazaofertas

Este documento resume los controles que la app aplica hoy y lo que falta
configurar fuera del repositorio (Firebase Console y despliegue). No existe
una app con "cero debilidades"; la meta es defensa en capas y que cualquier
revisión encuentre controles explícitos, no cabos sueltos.

## Identidad y sesiones

- La contraseña la guarda **Firebase Auth** (hash gestionado por Google); la
  app nunca almacena contraseñas.
- Registro con correo duplicado rechazado (`EMAIL_EXISTS`).
- Validación de contraseña nueva en el cliente y en el backend: 10–64
  caracteres, con mayúscula, minúscula, número y símbolo, que no sea común ni
  contenga el correo. El login acepta hasta 4096 (tope de Firebase) para no
  dejar fuera cuentas creadas en otro lado. Quien llame directo a Firebase con
  la API key pública se salta esta validación: la que manda es la *Password
  policy* de Firebase Console, que debe estar activa y exigida.
- Verificación de correo al registrar; el perfil muestra el estado y permite
  reenviarla.
- Móvil (#39, C-16): las reglas de Firestore exigen
  `request.auth.token.email_verified == true` para crear o editar reportes.
  La pantalla de Reportes explica el bloqueo y ofrece "Reenviar
  correo" y "Ya lo verifiqué"; este último recarga el usuario y fuerza un ID
  token nuevo, porque el anterior sigue trayendo `email_verified == false`.
- Tokens de Firebase verificados en Express con `verifyIdToken(..., true)`
  (incluye revocación). Las alertas se filtran por `req.usuario.uid`.
- El backend puede revocar refresh tokens al cerrar sesión (`/api/auth/cerrar`);
  la web renueva el token antes de llamar, para que la API no lo rechace por
  vencido. La web publicada usa la API desde D-11
  (`CAZA_API_URL=https://cazaofertas.duckdns.org`), así que cerrar sesión sí
  revoca el refresh token.
- Web: por defecto la sesión (idToken y refreshToken) vive en
  `sessionStorage`: se borra al cerrar el navegador y otra página del mismo
  origen abierta en otra pestaña no puede leerla. Solo con la casilla
  «Mantener sesión iniciada» (desmarcada por defecto) va a `localStorage`.
  Una sesión guardada antes de la casilla pasa a `sessionStorage` al abrir la
  web. Cualquier script del mismo origen en la misma pestaña podría leerla,
  así que la CSP no permite scripts de terceros ni `unsafe-inline` en
  `script-src`. En GitHub Pages el origen `dmi-2026.github.io` es compartido
  con otros repositorios de la organización; la solución completa es un
  origen propio (por ejemplo Firebase Hosting; pendiente de decidir).
  Sin conexión una sesión vencida se conserva; se borra solo si Firebase dice
  que el refresh token ya no sirve.
- En móvil el UID vive en Keystore/Keychain; el token lo maneja el SDK nativo.

## Web

- **CSP** por meta etiqueta: solo scripts propios, fuentes locales,
  imágenes de `images.weserv.nl`, `images.unsplash.com` y
  `static.promodescuentos.com`, y conexiones a la API
  (`https://cazaofertas.duckdns.org`) y a Firebase Auth (`identitytoolkit` y
  `securetoken`). También permite `http://localhost:3300` para una API local
  en desarrollo. La web publicada usa la API desde D-11
  (`CAZA_API_URL=https://cazaofertas.duckdns.org`): registro, inicio de
  sesión, recuperación, verificación y cierre pasan por `/api/auth/*`; solo la
  renovación del token va directo a `securetoken`. Las ofertas se leen de
  `datos/ofertas.json`, no de la API (D-14).
- Sin scripts de terceros (GSAP y Google Fonts se sustituyeron por Web
  Animations API y fuentes locales).
- Todo texto que viene del feed se escapa antes de insertarse en el DOM.
- Los enlaces de ofertas solo se abren si son `https`.
- El registro falso/local se eliminó; los guardados y alertas locales se
  declaran como tales.
- Service worker: network-first para código y datos, caché de respaldo para
  abrir sin conexión, y limpieza de versiones viejas. Una versión nueva se
  avisa con «Hay una versión nueva» y solo recarga al tocar «Actualizar» (#109).
- Avisos de precio de la web: se muestran con
  `registration.showNotification` (respaldo `new Notification`), solo con
  permiso del navegador y solo mientras la página está abierta. Al tocarlos,
  `sw.js` (`notificationclick`) enfoca la pestaña de la web o abre el alcance
  del propio service worker; nunca abre una URL que venga en el aviso.

## API Express

- CORS por lista de orígenes (`CORS_ORIGINS`); los orígenes `localhost` solo
  se aceptan fuera de producción.
- Rate limit por IP en global, productos, alertas y autenticación. Con
  `NODE_ENV=production` la API no arranca si `TRUST_PROXY` no se declara
  (`0` o `1`), para no compartir el límite entre todos los clientes.
- Cuerpo JSON máximo 16 KB; timeouts de cabeceras y request.
- Cabeceras `nosniff`, `DENY` de frames, `Referrer-Policy`,
  `Permissions-Policy`, CSP de API y HSTS tras proxy HTTPS.
- Errores internos sin rutas ni detalles; 404 y 400 en JSON. Solo un
  `AppError` público lleva su mensaje y su código al cliente; cualquier otro
  error (por ejemplo un `TypeError` por un campo que no es texto) responde un
  mensaje genérico según el estado (`Solicitud inválida.`, `Error interno.`…)
  con código `ERROR` (`respuestaDeError` en `src/seguridad.js`).
- Tope de alertas por usuario y global; crear alertas exige correo verificado
  (403), así unas cuantas cuentas desechables no llenan el tope global.
  La app crea alertas directo en Firestore con las mismas dos barreras en
  las reglas (C-21): crear o editar exige `email_verified` (borrar no) y el
  ID debe ser una ranura `{uid}_0` a `{uid}_49`, porque las reglas no pueden
  contar documentos. La API no pasa por las reglas, pero usa las mismas
  ranuras (primera libre, sin pisar una ocupada) y responde 409
  `LIMITE_ALERTAS` con las 50 llenas.
- Perfil (`usuarios/{uid}`, M-08): el registro y el login de la API lo crean
  si falta con firebase-admin, que no pasa por las reglas, así que la API
  aplica las mismas: solo `correo` (validado, ≤254) y `nombre` (≤60, sin
  caracteres de control), el uid de Firebase y `create`, que nunca pisa un
  perfil existente. Si falla, el log solo lleva el código del error, sin
  correo ni uid.
- Si Firebase falla por red al verificar un token responde 503, no 401.
- Avisos push de alertas (A-03, `src/servicios/avisosServicio.js`): con
  `AVISOS_ALERTAS=1`, cada 30 minutos la API lee como máximo 500 alertas
  activas y manda como máximo 200 avisos por corrida, para no abusar de la
  cuota de FCM. El mensaje solo lleva el término de la alerta, la tienda, el
  precio, el objetivo, el ID de la alerta y el enlace de la oferta si es
  `https`: nada de correo ni nombre. Los logs solo llevan conteos
  (`evaluadas`, `enviadas`, `fallidas`) y códigos de error, nunca uid, correo,
  término ni token. Si FCM responde que el token ya no sirve
  (`registration-token-not-registered`, `invalid-registration-token`,
  `invalid-argument`), la API borra `dispositivos/{uid}`.
- `ofertas.json` e `historial.json` se leen de archivos de solo lectura
  (`/datos`) y se vuelven a leer solo cuando cambia su fecha de
  modificación; un archivo dañado da 503 `SIN_DATOS` (búsqueda) o un
  historial vacío, nunca datos inventados.
- En producción detrás de Caddy (servidor de Oracle, D-11): `TRUST_PROXY=1` para que el rate
  limit use la IP real.
- Solo salen al cliente códigos de una lista blanca (`CODIGOS_PUBLICOS` en
  `authRutas.js`); cualquier otro código de Firebase o interno (por ejemplo
  `SIN_CONFIG` u `OPERATION_NOT_ALLOWED`) se devuelve como `ERROR`.

### Enumeración de cuentas

- **Inicio de sesión:** web, API y móvil responden "Correo o contraseña
  incorrectos" tanto si la cuenta no existe como si la contraseña está mal o
  la cuenta está deshabilitada (`EMAIL_NOT_FOUND`, `INVALID_PASSWORD`,
  `USER_DISABLED`).
- **Recuperar contraseña:** las tres capas muestran el mismo mensaje exista o
  no la cuenta; solo `EMAIL_NOT_FOUND` y `USER_DISABLED` (`user-not-found`
  y `user-disabled` en móvil) se tratan como éxito. Un fallo real (sin red, sin configuración, demasiados intentos)
  sí se informa, para no decir «te enviamos un enlace» cuando no salió.
- **Registro (riesgo aceptado):** "Ese correo ya está registrado" sí revela que
  la cuenta existe. Ocultarlo en la UI no protege nada, porque el endpoint
  `accounts:signUp` de Firebase responde `EMAIL_EXISTS` a cualquiera que tenga
  la API key pública. Se mitiga con el límite de intentos de Firebase y del
  backend, y activando *Email enumeration protection* en Firebase Console.

## Límites de entrada (C-12)

- La fuente de verdad es `apps/web/js/dominio/validacion.js`; la API la
  reexporta y la app Flutter replica las mismas reglas en
  `lib/core/validacion.dart`.
- Nombre 2–60, correo ≤254, contraseña 10–64 con composición y sin el correo,
  búsqueda ≤80, producto 2–120, tienda 2–80, descripción ≤500, zona ≤80,
  moneda 3 letras y precio entero positivo ≤10 000 000 000 centavos.
- Los controladores móviles validan antes de llamar al repositorio, aunque la
  vista omita el formulario.
- Los campos de Flutter usan `maxLength` e `inputFormatters`; los formularios
  web usan `maxlength` y recortan la búsqueda.

## Datos en Firebase

- Firestore: cada documento tiene reglas por `uid`; ofertas solo las escribe
  un editor; reportes, alertas y favoritos solo su dueño; `update` valida
  tipos, no solo el precio.
- Tokens de dispositivo (`dispositivos/{uid}`, C-22): el token de FCM del
  teléfono solo lo leen y escriben su dueño (reglas con `keys().hasOnly`,
  token de 20 a 4096 caracteres, plataforma `android` o `ios` y fecha ISO) y
  la API con Admin SDK para enviar el aviso. Se borra al cerrar sesión o al
  apagar los avisos en Ajustes (la app también llama `deleteToken()`), y la
  API lo borra si FCM lo invalida. `avisos/{alertaId}` (último aviso enviado)
  no lo lee ni escribe ninguna cuenta: solo la API.
- El proyecto no usa Firebase Storage (D-13, D-17): la foto del reporte se
  guarda en Firestore, en `fotos/{reporteId}`, y no hay bucket ni reglas de
  Storage. Solo su dueño la lee, la reemplaza o la borra; crearla exige
  correo verificado y que el reporte exista y sea suyo. Un reporte con
  `foto_url` se rechaza y `con_foto` solo acepta un booleano.

### Límites en las reglas (C-18)

Las reglas de Firestore validan tipos **y** los mismos límites que la app y la
API: longitudes de texto (producto 2–120, tienda 2–80, descripción ≤500, zona
1–80, nombre ≤60), precio ≤ 10 000 000 000 centavos, latitud ±90 y longitud
±180 y `creado` en ISO 8601; con `keys().hasOnly` un campo de más (como el
`foto_url` que ya no existe, D-13) se rechaza. Antes (C-14) solo validaban
tipos y un cliente modificado podía escribir textos de cualquier tamaño. Las
pruebas están en
`apps/mobile/rules-tests/firestore.rules.test.js`. Las reglas no pueden contar
documentos: el tope de reportes por usuario sigue pendiente (#39).

## Fotos de reportes (en la nube, solo su dueño, D-17)

- **Dónde se guardan:** la foto opcional del reporte se sube a Cloud Firestore,
  en `fotos/{reporteId}` (el id es el del reporte, `{uid}_N`), como un JPEG
  reducido en base64 con exactamente `uid`, `datos`, `tipo` (`image/jpeg`) y
  `creado`. No hay Firebase Storage (el proyecto no tiene bucket y crearlo
  exige el plan Blaze con tarjeta) ni subida a la API: un servidor que acepta
  archivos suma superficie de ataque. Reemplaza a D-13, que la dejaba solo en
  el teléfono y no cumplía guardarla en la nube con acceso restringido al
  dueño.
- **Acceso restringido al dueño (reglas probadas, C-23):** `fotos/{id}` solo se
  lee o borra si `resource.data.uid == request.auth.uid`. Crear o reemplazar
  exige correo verificado, un id de ranura `{uid}_0` a `{uid}_99`, que el
  reporte exista y tenga el mismo `uid`, los cuatro campos exactos, `tipo`
  `image/jpeg`, `datos` de hasta **450 000 caracteres** y que el `uid` no
  cambie. Otra cuenta no puede leerla, cambiarla ni borrarla. Las pruebas del
  emulador están en `apps/mobile/rules-tests/firestore.rules.test.js`.
- **Reducción antes de subir:** la app pide la foto con ancho máximo de 1024 px
  y calidad JPEG 60 y rechaza la que aun así pese más de **300 000 bytes**
  (`LimitesApp.fotoMaxBytes`; en base64, ~400 000 caracteres, por debajo del
  tope de las reglas) con «La foto pesa demasiado; acércate más o elige otra».
- **Se borra con el reporte:** al borrar el reporte, la app borra
  `fotos/{id}` y la copia local; si la nube falla, el reporte igual se borra y
  el fallo se registra sin datos personales (solo el tipo de error). Quitar la
  foto al editar borra el documento y deja `con_foto: false`.
- **Copia local (caché):** la app conserva una copia en el directorio privado
  de la app (`getApplicationDocumentsDirectory()/fotos_reportes/{uid}/{id}.jpg`),
  que otras apps no pueden leer, para «Ver foto» sin red; en otro teléfono o
  tras reinstalar, la foto se descarga de Firestore. Se borra con su reporte y
  al desinstalar; al cerrar sesión se conserva, pero la app solo busca fotos
  del `uid` de la sesión. Las fotos de reportes anteriores a D-17, que solo
  están en el teléfono, se ofrecen al editar el reporte y no se suben solas.
- **`foto_url` sigue rechazado:** el documento `reportes/{id}` no lleva
  `foto_url`; un reporte creado antes con ese campo se sigue leyendo (se
  ignora) y al editarlo la app lo borra, porque las reglas no lo aceptan.
- **Sin path traversal:** la ruta se arma solo con el `uid` y el id del
  reporte, y ambos deben cumplir `^[A-Za-z0-9_-]{1,128}$`; un id con `/`, `\`
  o `..` se rechaza (`segmentosFotoLocal` en
  `apps/mobile/lib/capacidades/servicio_foto.dart`). El nombre o la ruta del
  archivo elegido nunca se usan.
- **Validación por contenido, no por extensión (C-15):** antes de subir, la
  app lee los primeros bytes y solo acepta **JPEG** (`FF D8 FF`) de hasta
  **300 000 bytes**; un PNG o WebP de la galería también se rechaza con aviso.
  Un ZIP, HTML, SVG o PDF renombrado a `.jpg` se rechaza y, si llegara a
  intentarse al guardar, el reporte se conserva sin foto y se avisa
  (`apps/mobile/lib/core/validacion_imagen.dart`,
  `apps/mobile/lib/capacidades/almacenamiento_fotos_nube.dart`).
- **Integridad del feed:** las ofertas de la web pasan por
  `validarItemFeed` (título/tienda strings, precio entero positivo y enlace
  https) y el proxy de imágenes solo acepta `https`. La API también exige
  `https` y longitud máxima en `enlace` e `img`.

## Pendientes de configuración externa (no son código)

Los pasos de consola de Firebase (reglas, dominio, correos, política de
contraseñas y App Check), con el estado al 2026-12-07 y cómo comprobar y volver
atrás cada uno, están en [`docs/tareas-consola.md`](docs/tareas-consola.md).

1. **Firebase Console → Password policy:** hecho el 2026-12-06. Modo
   *Exigir*, 10–64 caracteres, mayúscula, minúscula, número y símbolo; ya no
   se puede saltar llamando directo a Firebase.
2. **Authentication → Authorized domains y reglas de Firestore:** dominio
   `dmi-2026.github.io` agregado el 2026-12-06; reglas republicadas el
   2026-12-07 con C-21, D-13 (reportes sin `foto_url`) y C-22 (`dispositivos` y
   `avisos`).
3. **App Check (#39):** registrado en consola el 2026-12-07 (tarea 5 de
   [`docs/tareas-consola.md`](docs/tareas-consola.md)) con Play Integrity y el
   SHA-256 de la llave de release (`B7:A4:3F:93:…:BB:3F:03`). La app ya lo
   activa (`lib/core/app_check.dart`): Play Integrity en Android y DeviceCheck
   en iOS para release; el proveedor de depuración en debug.
   **Límite conocido:** mientras el APK se instale a mano (sin Google Play),
   Play Integrity no reconoce la app y sus peticiones llegan *sin verificar*.
   Por eso App Check solo mide y **nunca se enciende *Aplicar***: con él
   encendido, el APK instalado a mano dejaría de leer y escribir en
   Firestore. Se podrá exigir solo si la app se distribuye por Google Play
   (con la llave de Play App Signing registrada). La API no lo usa: entra a
   Firestore con firebase-admin, que no pasa por App Check, y ya tiene
   límites de tasa y token de sesión.
   Las restricciones de API key por dominio o paquete tampoco se aplican: la
   web y la app Android comparten la llave pública (ver *Lo que NO hay que
   hacer* en la guía de consola).
4. **Plantillas de correo y URL de acción:** bloqueadas por Firebase en este
   proyecto (API y consola) y aceptadas así (D-12). Los correos salen en
   español con la página genérica de Firebase, que respeta la política del
   punto 1. Si se desbloquean, los pasos están en `docs/correos-firebase.md`.
5. **Despliegue API (D-11):** Docker en la VM de Oracle detrás de Caddy, sin
   puertos publicados, con la cuenta de servicio `cazaofertas-api` (solo
   *Firebase Authentication Admin*, *Cloud Datastore User* y *Firebase Cloud
   Messaging API Admin*, este último para los avisos push) como archivo de
   solo lectura (`FIREBASE_SERVICE_ACCOUNT_FILE`). Pasos, comprobación y
   cambio de llave en `docs/despliegue-oracle.md`.
6. **Android release:** crear `android/key.properties` y firmar con release;
   sin ese archivo el build de release falla a propósito y el de debug sigue
   funcionando (#42).

## Riesgos conocidos (sin resolver)

Lo que todavía no está resuelto, para que no se dé por cerrado:

| Riesgo | Qué pasa | Qué lo resuelve | Quién |
| --- | --- | --- | --- |
| Origen compartido en GitHub Pages | Mitigado: sin «Mantener sesión iniciada» la sesión no queda en `localStorage`. Con la casilla marcada, una página publicada en otro repositorio de la organización podría leerla. Hoy solo `offer-tracker` tiene Pages | Publicar la web en un origen propio (hosting pendiente de decidir) | Equipo, al decidir el hosting |
| La web y la app dependen de un solo servidor | Desde D-11 el inicio de sesión de la web pasa por la API de Oracle; si la VM se cae, nadie inicia sesión en la web (las ofertas de la portada sí se ven: salen de `datos/ofertas.json`, D-14). La búsqueda de la app y los avisos push también se detienen. La cuenta gratuita de Oracle puede recuperar VM ociosas | `salud-api.yml` revisa `/api/salud` cada 15 minutos y avisa por correo si falla (`docs/despliegue-oracle.md`); volver a `CAZA_API_URL = ''` es el plan B | Equipo |
| Correo y UID de la cuenta editora en el historial de git | Se quitaron de los archivos actuales, pero siguen en commits viejos. El UID solo no da acceso | Contraseña fuerte en esa cuenta; quitarle el rol de editor cuando no se necesite | Dueño de la cuenta |

## Pruebas

Los totales por suite y qué cubre cada archivo están en
[`docs/pruebas.md`](docs/pruebas.md) (al 2026-12-09: web 292, API 180, feed
22, Flutter 390 y reglas de Firestore 47, estas últimas con el emulador).
Las de seguridad incluyen:

- Web: regresiones de los dos `ReferenceError` de arranque, del caché del
  service worker, de la integridad del feed y de la sesión en
  `sessionStorage`/`localStorage`.
- API: cabeceras, CORS, rate limit, puente de auth, errores sin detalles
  internos, paridad de la validación compartida, URLs de ofertas, despliegue
  (sin puertos, llave como archivo) y avisos push con FCM falso.
- Móvil: validación de imágenes por contenido, ruta local de la foto sin path
  traversal y reglas de Firestore (dueño, límites de C-18, ranuras de C-21 y
  `dispositivos`/`avisos` de C-22).

## Legal de contenido

- La fuente de descuentos son los RSS públicos de Promodescuentos (20 feeds,
  D-18, pedidos de uno en uno con pausa cada 30 minutos). Su `robots.txt`
  permite esos endpoints, pero sus términos prohíben reproducir contenido sin
  autorización.
- La web y la app muestran atribución y enlace a la publicación original. Las
  miniaturas no se alojan: se piden a través del proxy público
  `images.weserv.nl`, que las descarga del CDN de la fuente
  (`scripts/actualizar-ofertas.mjs` guarda la URL original; `js/ofertas.js`
  en la web y `proveedorPreciosServicio.js` en la API arman la del proxy).
  Para producción se recomienda autorización o API oficial.
