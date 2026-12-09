# Changelog

Todos los cambios relevantes de Cazaofertas se documentan en este archivo.
El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/)
y el proyecto usa versionado semántico.

## [Sin publicar]

### Corregido

- El APK mostraba siempre las ofertas empaquetadas al compilar («hace 5 días»,
  unas 25) y nunca las del cron. Ahora la interfaz de la web baja
  `datos/ofertas.json` y `datos/historial.json` publicados (https, 8 s, máximo
  3 MB), abre de inmediato con el respaldo empaquetado y se actualiza al llegar;
  sin red, con JSON inválido o con lista vacía se queda con lo que tenía. Una
  oferta mal formada no tira a las demás. Los archivos de respaldo se
  refrescaron (368 ofertas). Versión `3.2.2+11`.
- El botón «Ir» de la ficha no hacía nada en el teléfono: en Android 11 o
  posterior `canLaunchUrl` devuelve `false` si el manifiesto no declara que la
  app consulta enlaces https. Se agregaron las consultas `VIEW` https/http,
  «Ir» ya no depende de `canLaunchUrl` (solo abre https) y, si no se puede
  abrir, avisa «No pudimos abrir el enlace». Versión `3.2.1+10`.
- Prueba de la API «responde 201 solo después de que Firestore confirma» era
  inestable (esperaba 50 ms fijos); ahora espera a que la petición llegue.

### Cambiado

- El APK entrega la interfaz amarilla de la web (`CazaApp`) y no la verde
  nativa (D-19). Release `v3.2.0` (`3.2.0+9`) firmada con la llave estable.
  El diseño de la web ahora cumple la rúbrica: foto en la nube, biometría,
  lector de códigos con permiso, WhatsApp, recordatorio, voz y «Mis reportes»
  (ver, editar y borrar). `apk.yml` sigue siendo solo de pruebas.

### Agregado

- Ofertas reales: de 25 a unas 390. Cada feed de Promodescuentos entrega solo
  30 ofertas y `?page=` no pagina, así que `scripts/actualizar-ofertas.mjs`
  ahora lee 20 feeds (`todas`, `nuevas`, `hot` y 17 categorías), quita los
  repetidos por clave, los ordena de la más nueva a la más vieja y descarta
  las de más de 14 días (D-18). Los feeds se piden de uno en uno con 1.5 s de
  pausa y uno que falle no tira a los demás. La web, la API y los avisos de
  alertas usan el mismo `ofertas.json`, así que no hace falta una app nueva.

### Cambiado

- Diseño de la web: la ficha de oferta envía por WhatsApp (número validado, `wa.me`) y comparte con la hoja del sistema; Cuenta → Ajustes tiene el interruptor del recordatorio diario de las 9:00 con permiso en contexto y los tres estados; la barra de búsqueda tiene micrófono. Reutiliza los servicios de `capacidades/`, `notificaciones/` y `busqueda/`.
- El diseño de la web (`CazaApp`) cumple las capacidades de la rúbrica con los
  servicios ya probados: «Reportar precio» reduce, valida y sube la foto a
  `fotos/{id}` (`con_foto`, y si falla conserva el reporte), pide cámara y
  ubicación con sus tres estados y la alternativa, y confirma con biometría
  (O1) antes de publicar; nueva pantalla «Mis reportes» (Cuenta → Ajustes) para
  ver, editar y borrar reportes y su foto.
- Diseño de la web: el lector de códigos del buscador (O2) explica la cámara antes de abrirla, maneja los tres estados del permiso (con la alternativa de escribir a mano y «Abrir ajustes») y solo devuelve códigos válidos y normalizados, reutilizando `pedirPermisoExplicado` y `ServicioQr`.
- `historial.json` descarta las series sin movimiento por más de 30 días, para
  que no crezca sin fin con tantas ofertas rotando.

### Cambiado

- Release `v2.1.0` (`2.1.0+3`): APK arm64 y AAB firmados con la llave estable
  del equipo (certificado `B7A4…3F03`), con sus hashes en
  `docs/distribucion/README.md`. Incluye la foto del reporte en la nube (D-17),
  los reportes de la web en ranuras `{uid}_N` y la paridad de la web en móvil.
- `apk.yml` queda como flujo de **pruebas**: su APK usa una llave temporal, se
  publica como pre-release (`apk-*`), ya no se marca como «Latest» y toma la
  versión de `pubspec.yaml` en vez de un `2.0.0` fijo. El APK que se entrega es
  el de la Release `v*`.

### Corregido

- Ajustes > Acerca de mostraba «Versión 1.0.0 (1)» escrito a mano; ahora lee
  `lib/version_app.dart` y `test/version_app_test.dart` falla si no coincide
  con `pubspec.yaml`.
- Totales de pruebas y datos de distribución puestos al día en
  `docs/pruebas.md`, `docs/estado.md`, `SECURITY.md` y `docs/distribucion/`
  (Flutter 333, reglas 47, API 180, feed 15, web 265 = 840).

### Seguridad

- Pruebas de reglas: `overrides` sube `tar` a ^8.1.4 dentro de
  `firebase-tools` y quita la única alerta alta de `npm audit` en
  `apps/mobile/rules-tests` (solo herramienta de pruebas; quedan 14
  moderadas sin arreglo seguro, `docs/dependencias.md`).

- API: los errores internos ya no llegan al cliente. `POST /api/alertas` con
  `productoId` numérico o `moneda` arreglo respondía
  `400 {"error":"productoId.trim is not a function"}`; ahora la validación
  exige texto y `respuestaDeError` (`src/seguridad.js`, también en el
  manejador global) solo muestra el mensaje de un `AppError` público: todo
  otro error responde un mensaje genérico por estado con código `ERROR`.

- Reglas de Firestore: crear o editar alertas exige correo verificado, igual
  que `POST /api/alertas` (borrar no), y el ID debe ser `{uid}_0` a
  `{uid}_49`, lo que limita a 50 alertas por usuario desde la app (C-21). La
  app usa la primera ranura libre, explica el bloqueo si falta verificar el
  correo y avisa al llegar al máximo. Publicadas el 2026-12-06.

- Firebase Auth exige la *Password policy* (10–64, mayúscula, minúscula,
  número y símbolo) desde el 2026-12-06, también al llamar directo a Firebase
  o en su página de restablecimiento, y `dmi-2026.github.io` quedó como
  dominio autorizado. Las plantillas de correo siguen siendo las genéricas en
  español porque Firebase bloquea editarlas en el proyecto (D-12).

- Web: la sesión ya no se guarda en `localStorage` por defecto. Sin la nueva
  casilla «Mantener sesión iniciada» (desmarcada) vive en `sessionStorage` y
  se borra al cerrar el navegador; así otra página del origen compartido
  `dmi-2026.github.io` no puede leerla desde otra pestaña. Las sesiones
  guardadas antes pasan a `sessionStorage`. SECURITY.md suma «Riesgos
  conocidos» con lo que sigue sin resolver.

- `rules-tests`: `npm audit fix`, `firebase-tools` 15.38.1 y `@grpc/grpc-js`
  ^1.14.7 para `@firebase/firestore`. De 23 alertas de Dependabot quedan 15
  moderadas/altas dentro de `firebase-tools`, sin arreglo compatible; solo
  afectan a la herramienta de pruebas, no a lo que se distribuye (C-20).

- Las reglas de Firestore aplican los mismos límites que la app y la API
  (longitudes, precio máximo, coordenadas en rango, fecha ISO y `foto_url`
  solo con la ruta propia). Antes solo validaban tipos (C-18, reemplaza a
  C-14).
- Crear o editar reportes y subir fotos exige correo verificado en las reglas
  de Firestore y Storage (#39, C-16). La app explica el bloqueo en Reportes y
  permite reenviar el enlace o comprobar la verificación.
- La foto de un reporte ya no se guarda como enlace de descarga con token
  (visible para cualquiera que tuviera el enlace, sin pasar por las reglas):
  `foto_url` guarda la ruta en Storage y la app la muestra con «Ver foto»
  mediante `getData()`, que solo funciona para el dueño. Editar un reporte
  anterior sustituye su enlace (#49).
- La app activa App Check (Play Integrity / DeviceCheck en release, proveedor
  de depuración en debug) para que Firestore y Storage puedan exigir que las
  peticiones vengan de la app. La exigencia se enciende en la consola
  (SECURITY.md); si App Check falla, la app arranca igual (#39).

### Agregado

- Web (#122): filtro por categoría en el inicio, con chips desplazables
  («Todas» + categorías por cantidad de ofertas) que se combina con la
  búsqueda y el filtro de tienda.
- Web (#116): la foto del reporte se reduce (1024 px, JPEG de máximo 300 000
  bytes con calidad 0.6, 0.5 y 0.4; si no cabe se rechaza con «La foto pesa
  demasiado; acércate más o elige otra») y, con sesión, se guarda en la nube
  en `fotos/{id}` (`uid`, `datos` en base64, `tipo`, `creado`) con
  `con_foto: true` en el reporte. Si la foto falla el reporte se conserva y se
  avisa; sin sesión la foto queda en el navegador si cabe. «Mis reportes» en
  Cuenta ofrece «Ver foto» y «Borrar» (borra también la foto). `Nube` suma
  `leer` y `uid`.

- APK de release firmado con una llave propia (fuera del repositorio) y
  publicado como versión preliminar en GitHub Releases. La guía de consola
  suma la tarea 5 (registrar la app en App Check con el SHA-256 de esa llave,
  sin *Aplicar*) y pide volver a publicar las reglas (`docs/tareas-consola.md`,
  `SECURITY.md` pendiente 3).

- Avisos push de las alertas de precio (FCM, D-05, A-03). La API
  (`src/servicios/avisosServicio.js`, `AVISOS_ALERTAS=1`) revisa cada 30
  minutos las alertas activas contra las ofertas del día y, si una oferta cuyo
  título contiene todas las palabras de la búsqueda está al precio objetivo o
  menos, manda un aviso al teléfono del dueño; no repite la misma oferta si no
  bajó más ni avisa más de una vez cada 12 horas por alerta (D-15). Borra los
  tokens que FCM invalida y sus logs solo llevan conteos. La app
  (`firebase_messaging`) guarda el token en `dispositivos/{uid}` cuando hay
  sesión y permiso (pedido con explicación al crear una alerta o desde el
  nuevo interruptor «Avisos de precio» de Ajustes), lo borra al cerrar sesión
  o apagar los avisos, muestra los avisos en primer plano en el canal
  «Avisos de precio» y al tocar uno abre Alertas. Reglas nuevas para
  `dispositivos` y `avisos` (C-22, M-10) con sus pruebas de emulador. Los
  textos que prometían avisos ahora dicen cuándo llegan, y el recordatorio
  diario local dice que es un recordatorio.

- Monitoreo de la API: `.github/workflows/salud-api.yml` revisa
  `https://cazaofertas.duckdns.org/api/salud` cada 15 minutos y GitHub avisa
  por correo si falla tres veces seguidas (`docs/despliegue-oracle.md`).

- `docs/tareas-consola.md`: guía para quien tenga acceso a la consola de
  Firebase (reglas, dominio autorizado, correos con `accion.html` y política
  de contraseñas), con el estado real al 2026-12-06, cómo comprobar y cómo
  volver atrás cada paso, y lo que no hay que hacer.


- La web publicada y la app usan la API del servidor de Oracle
  (`https://cazaofertas.duckdns.org`, D-11): login, registro y cierre de
  sesión pasan por `/api/auth/*`, así que cerrar sesión revoca el refresh
  token, y las búsquedas usan `/api/productos`. La app la usa por defecto en
  release (`lib/core/api_url.dart`), sin necesidad de `--dart-define`.

- API en Docker para el servidor de Oracle Cloud (D-11): `apps/api/Dockerfile`
  (Node 22 Alpine fijado por digest, sin root, chequeo de `/api/salud`) y
  `apps/api/despliegue/` con el Compose (sin puertos publicados, solo lectura,
  sin capacidades, 256 MB), el sitio de Caddy para
  `cazaofertas.duckdns.org` y un timer que actualiza `ofertas.json` desde
  Pages cada 30 minutos. La cuenta de servicio se puede dar como archivo con
  `FIREBASE_SERVICE_ACCOUNT_FILE`, así no queda en variables de entorno. Guía
  en `docs/despliegue-oracle.md`.

- Correos de cuenta en español: la web, la API y la app los piden con idioma
  `es`, así que el correo y la página de su enlace salen en español.
- `accion.html`: página propia, con el diseño de Cazaofertas, para
  restablecer la contraseña y verificar o recuperar el correo. Exige la misma
  contraseña que el registro antes de mandarla a Firebase. Se activa con la
  «URL de acción personalizada» de la consola (`docs/correos-firebase.md`).
- API: las alertas se guardan en la colección `alertas` de Firestore
  (`ALERTAS_DB=firestore`) con el mismo documento que la app, así que una
  alerta creada por la API aparece y se puede pausar en la app, y al revés.
  `POST /api/alertas` responde 201 cuando Firestore confirmó la escritura (503
  si falla) y `GET` lee de Firestore. Solo MXN (M-07). Repositorio de PanAdir
  en `src/db/` (#67).

### Corregido

- Web (#116): los reportes usan ranuras `{uid}_N` (N de 0 a 99) en vez de un
  id aleatorio, como exigen las reglas de Firestore desde el 2026-12-09; sin
  esto, todo reporte de la web habría fallado con «No se pudo subir». Se usa
  la primera ranura libre de la nube; con 100 reportes avisa «Llegaste al
  máximo de 100 reportes; borra alguno.». Los pendientes con id viejo reciben
  una ranura libre al subirlos y cambian de id local.

- App móvil (#108), arreglos de lo que no funcionaba o engañaba:
  - O1: la biometría siempre fallaba. `MainActivity` hereda de
    `FlutterFragmentActivity` (lo exige `local_auth`) y solo se considera
    disponible con una huella o rostro registrado (`getAvailableBiometrics`);
    sin biometría, guardar un reporte pide confirmar en un diálogo (antes,
    una casilla).
  - P3: los recordatorios programados nunca llegaban. El manifest declara
    `ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver` y
    `RECEIVE_BOOT_COMPLETED`, como pide `flutter_local_notifications` 22.
  - Voz: el micrófono de Buscar no hacía nada en Android 11+. Se agrega la
    consulta `android.speech.RecognitionService`, el idioma es `es-MX` y la
    pantalla muestra «Escuchando…» o «La búsqueda por voz no está disponible
    en este teléfono».
  - «Reportar esta oferta» no hacía nada: ahora abre Reportes con producto,
    tienda y precio prellenados.
  - Cuenta: el formulario «Oferta en Firestore» y la lista del catálogo solo
    se muestran a cuentas de `editores/{uid}` (para las demás siempre
    fallaba), con textos de usuario.
  - Inicio ya no muestra datos inventados («Bajaron de precio», la tarjeta
    fija «Audífonos Bluetooth») ni «Ver todo», que abría Buscar vacía.
  - Comparación: «N ofertas» (no «tiendas»), «MÁS BARATA» en una sola oferta
    (la de menor precio) y la ficha muestra el producto de cada fila,
    resalta la más barata (no la que se tocó) y se titula «Otras ofertas
    para «término»». «Historial de precios» se oculta si no hay datos.
  - Favoritos guarda el nombre del producto de la oferta (o el término si no
    trae nombre); los guardados antes con el término se siguen reconociendo.
  - Escáner: explica y pide la cámara antes de abrirse (no repite la
    explicación si ya está concedida), si falla lo dice en español con
    «Abrir ajustes», y el código va a la descripción («Código: …») en lugar
    de sobrescribir «Producto».
  - WhatsApp: un número de 10 dígitos se envía con la lada 52.
  - Los reportes son privados: los textos dicen «guardar» (no «publicar») y
    aclaran que solo los ve quien los hizo.
  - Los errores de Firestore en reportes, alertas y favoritos usan
    `FirebaseException.code` (antes nunca coincidía y todo era genérico).
  - Alertas sin correo verificado muestra el aviso para verificarlo y
    desactiva «+» (antes decía «No se pudo guardar.»); «1 alerta activa» en
    singular.
  - Ajustes: el aviso de privacidad ya no menciona un «correo del equipo» y
    la tarjeta de perfil no tiene un ícono de editar que no hacía nada.
  - Sin códigos de rúbrica en pantalla («(O1)», «(O2)»).
  - Reportes: al usar la ubicación la zona dice «Cercana a mi ubicación»; el
    diálogo explicativo solo aparece si el permiso no está concedido, y
    elegir una zona a mano descarta la ubicación.
  - Buscar: «Ordenar» en lugar de «Filtros», «Sugerencias» en lugar de
    «Búsquedas populares», y cada fallo de la API tiene su mensaje (sin red,
    servidor sin datos `503 SIN_DATOS` u otro error).
- Web (#109): el scroll infinito repetía ofertas (12 tarjetas iguales con un
  solo resultado); ahora pinta cada oferta una vez, oculta el indicador al
  terminar y el contador usa plural correcto («1 oferta»).
- Web (#109): las alertas nunca detectaban una baja real porque el id de la
  oferta (`rN-clave`) cambiaba en cada actualización y se usaba el precio
  congelado. El id ahora es estable (`po-{clave}` en `ofertas.json`,
  `real-{clave}` en la web, M-09), los guardados viejos se migran solos y las
  alertas solo se comparan con las ofertas de hoy.
- Web (#109): los avisos de precio usan `registration.showNotification` del
  service worker (`new Notification` lanzaba TypeError en Chrome Android) y
  `sw.js` enfoca o abre la web al tocarlos.
- Web (#109): quitar un guardado ya no borra la copia que usa una alerta; una
  alerta cuya oferta ya no está se sigue viendo y se puede borrar. Quitar
  desde Guardados vacía el corazón de la portada.
- Web (#109): al cargar ya no aparece el catálogo de ejemplo (8 productos
  inventados) como si fueran ofertas: se muestra «Cargando ofertas…» y, si
  falla, el error con «Reintentar» (D-14). Los guardados del catálogo de
  ejemplo se descartan.
- Web (#109): búsqueda sin resultados dice «Sin resultados en las ofertas de
  hoy para «…»» con «Limpiar búsqueda» (antes «Limpiar filtros» sin filtros);
  «Compartir» incluye el enlace https de la oferta.
- Web (#109): textos honestos. Las alertas de la web se guardan en este
  navegador y se revisan solo con la página abierta («Crear alerta» en vez de
  «Avisarme»); el historial de un día ya no promete la línea «mañana»; la
  cuenta explica que es la misma de la app y que guardados y alertas de la
  web no se suben (sin «Tu cuenta es real» ni la caja «Productos»). Título,
  hero y `manifest.json` dicen «Las mejores ofertas del día en México» en vez
  de «Compara precios entre tiendas».
- Web (#109): cada despliegue recargaba la página sola mientras se escribía;
  ahora aparece «Hay una versión nueva» con «Actualizar».
- Web (#109): `[hidden]` ya no lo anula `.btn{display:inline-flex}` (el botón
  «Activar avisos» se veía con permiso denegado).
- Web (#109): el 429 del limitador de la API muestra «Demasiados intentos.
  Espera un minuto e inténtalo de nuevo.» y `SIN_CONEXION` «No pudimos
  conectar con el servidor. Revisa tu conexión.» (antes, un error genérico).
- Web (#109): un solo término «Guardados», «Iniciar sesión» en el encabezado y
  el acceso, plurales («1 guardado», «1 alerta»), sin «v1.0» fijo,
  `legal.html` dice «encabezado» y ya no remite a un contacto inexistente.

- API (#103): quien se registraba desde la web tenía cuenta en Firebase Auth
  pero no perfil `usuarios/{uid}` en Firestore (solo la app lo creaba). Ahora
  el registro lo crea con `{correo, nombre}` y el login lo crea si falta, sin
  pisar uno existente (M-08), con `ALERTAS_DB=firestore`. Si Firestore falla,
  el registro y el login responden igual y el log no lleva correo ni uid.
- API: `GET /api/productos/:id/historial` lee el historial real
  (`historial.json`, por `HISTORIAL_JSON`, recargado por mtime) en vez de una
  serie inventada para `prod-001`; sin archivo o sin serie responde `[]` con
  `fuente: "sin-historial"`. `actualizar-ofertas.sh` baja también
  `historial.json` de Pages con la misma validación y movimiento atómico, y el
  Compose pasa `HISTORIAL_JSON=/datos/historial.json`.
- API: `POST /api/alertas` usa la primera ranura libre `{uid}_0`…`{uid}_49`
  (C-21) en vez de `randomUUID`, con `create()` para no pisar una ranura que
  la app ocupó; con las 50 llenas responde 409 `LIMITE_ALERTAS` (antes 429).
- API: el catálogo de ejemplo siempre sale con `fuente: "catalogo-simulado"` y
  un `aviso`; en producción nunca se sirve: sin `ofertas.json` válido
  `GET /api/productos` responde 503 `SIN_DATOS` (la web y la app ya lo
  muestran como búsqueda no disponible).
- API: `.env.example` arranca tal cual en desarrollo (`NODE_ENV=development`,
  `ALERTAS_DB` vacía, sin JSON de ejemplo inválido), suma `HISTORIAL_JSON`,
  `PRECIOS_CACHE_TTL_MS` y `FIREBASE_SERVICE_ACCOUNT_FILE` y quita
  `API_BASE_URL` (es el `--dart-define` de Flutter, documentado en el nuevo
  `apps/mobile/README.md`). Una prueba exige que cada variable que lee `src/`
  esté documentada.
- Docs de la API: sin menciones a Render/Heroku tras D-11 (README,
  `.env.example`, mensajes de `seguridad.js`, SECURITY.md); el README trae la
  tabla real de rutas, el CORS real y las variables; `docs/03-integraciones.md`
  ya no promete servir «la última copia en caché» si falla el proveedor y
  aclara que el modo `generico` no tiene URL configurada (desarrollo o
  proveedor futuro); `docs/05-datos.md` cambia «UUID v4 para alertas» por las
  ranuras C-21.

- Web: los íconos fijos de `index.html` (buscador, barra lateral, Guardados e
  Ingresa) no se veían desde el refactor `19e1463`, que quitó
  `Iconos.pintar(document)` del arranque. Una prueba exige que el arranque los
  pinte. Además: marca de Cazaofertas arriba del riel de escritorio, subtítulo
  alineado con el título, el origen de los datos como píldora y un ícono en
  «Ofertas».


- App: la ficha ya no inventa una gráfica de 30 días ni «el precio bajó X%»
  (era una serie generada a partir del precio). Sin historial real dice
  «Todavía no tenemos historial de precios»; con datos reales dibuja la
  gráfica y resume mínimo y máximo.
- App y API: una búsqueda ya no se rellena con ofertas que no coinciden. La
  tarjeta muestra el producto y la etiqueta «MEJOR» pasa a «MÁS BARATA»,
  porque los resultados pueden ser productos distintos. Si la API responde con
  su catálogo de ejemplo, la lista lo avisa.
- App: «Ordenar por cercanía» aclara que las ubicaciones de las tiendas son de
  ejemplo.
- Cuenta móvil: en «olvidé mi contraseña», un correo que Firebase rechaza
  dice «Escribe un correo válido» (antes «Correo o contraseña incorrectos») y
  una cuenta deshabilitada recibe la misma respuesta que una que existe. Un
  error que no es de Firebase (canal de plataforma, tiempo agotado) ya no
  escapa sin mensaje. El login acepta contraseñas de más de 64 caracteres y el
  registro avisa si el correo de verificación no salió.
- Cuenta web y API: los errores de Firebase que traen detalle
  (`TOO_MANY_ATTEMPTS_TRY_LATER : …`) ya se traducen a su mensaje en vez de
  «No pudimos completar la operación», y la API conserva su estado (429, 400).
- Cuenta web: sin conexión, una sesión vencida ya no se borra; solo se cierra
  si Firebase dice que el refresh token no sirve (revocado, vencido, cuenta
  deshabilitada).
- Cuenta web: cerrar sesión con la API revoca con un token renovado (antes
  mandaba el vencido y la API respondía 401 sin revocar nada).
- Cuenta web y API: después de iniciar sesión se lee el perfil, porque el
  login de Firebase no trae `emailVerified` y el perfil mostraba «correo sin
  verificar» a cuentas ya verificadas. `/api/auth/yo` también lo lee del
  perfil y no del token, que puede ser viejo.
- Cuenta web y API: el registro avisa si el correo de verificación no se pudo
  enviar (antes decía «Revisa tu correo» siempre) y rechaza contraseñas que
  contienen el correo también en la web.
- Cuenta web y API: el login acepta contraseñas de más de 64 caracteres (tope
  de Firebase, 4096); el de 64 queda solo para contraseñas nuevas.
- Olvidé mi contraseña (web y API): solo «la cuenta no existe» o «está
  deshabilitada» se responde como éxito; sin red, sin configuración o con demasiados intentos se muestra
  el error en vez de un falso «te enviamos un enlace». El botón muestra
  «Enviando enlace…», no se puede pulsar dos veces y el aviso de éxito ya no
  sale en la caja roja de error; se anuncia a lectores de pantalla.
- Historial de precios: desde el 2026-12-04 `historial.json` no se volvía a
  escribir (la serie previa se editaba en su lugar y la comparación siempre
  daba «sin cambios»), así que ninguna oferta publicada tenía gráfica. Las
  pruebas ahora leen el archivo, no solo el valor devuelto.
- Web: el precache del service worker no incluía `js/main.mjs` ni
  `js/dominio/*`, que carga `index.html`; si la primera visita sin red llegaba
  antes de que esos archivos se guardaran en tiempo de ejecución, la app no
  arrancaba. Pruebas nuevas del service worker, el cliente de la API,
  componentes, la trampa de foco, el registro PWA, `app.js` y lo que faltaba
  de `cuentas.js` (87 → 143), y `npm run check` revisa todos los scripts
  (#52).
- Pruebas de Flutter (#52): 45 nuevas (137 → 182) para los repositorios de
  Firestore (con `fake_cloud_firestore`, C-19), los flujos de
  `FirebaseAuthRepository` (registro con reversión, verificación), las
  notificaciones locales, Inicio, la navegación de `AppShell` y el lector QR.
  La pestaña Alertas recibe su repositorio como Favoritos y Reportes
  (`repositorioAlertas`), así que se puede probar sin Firebase.
- Pruebas de la API (#52): 15 fallaban según las variables del ambiente
  (`PRECIOS_PROVEEDOR`, `ALERTAS_DB`, `RATE_LIMIT_*`): ahora cada prueba fija
  sus dependencias y `check.sh` repite la suite con un ambiente hostil. Pruebas
  nuevas del middleware de token y de `verificarConFirebase` (el cliente de
  Auth se puede inyectar), y aserciones que comparan contenido en vez de
  longitudes o valores verdaderos (UUID con regex, mensaje exacto).
- API: con `firebase-admin` 14 (desde el 2026-11-28) ya no existen
  `admin.credential` ni `admin.auth`, así que la verificación de tokens fallaba
  como «error de configuración» y toda petición a `/api/alertas` con sesión
  respondía 500. `src/firebaseAdmin.js` usa la API modular y comparte una sola
  app entre auth y Firestore. Esa versión exige Node 22: con Node 20, `npm ci`
  omite `@google-cloud/firestore`; el CI pasa a Node 22 y la API lo declara en
  `engines`.
- Accesibilidad de la app móvil (#53): el texto secundario (`ColoresApp.gris`)
  sube de 3.97:1 a AA; en tema oscuro el texto de los botones rellenos pasa de
  4.3:1 a 5.8:1; «Ver todo» y el corazón de cada oferta en Buscar llegan a
  48 dp de área táctil; el botón flotante de Alertas tiene nombre («Nueva
  alerta»); las tarjetas tocables de Inicio, Buscar y Favoritos se anuncian
  como botón en TalkBack. Lo fijan pruebas con `meetsGuideline`.
- Android: ubicación y micrófono dejan de ser hardware obligatorio
  (`uses-feature required="false"`); Android los deducía de sus permisos y una
  tienda ocultaría la app a equipos sin GPS o micrófono, aunque tiene
  alternativa para ambos. `docs/permisos.md` registra los permisos del APK
  release con su origen y quita la alternativa «PIN», que ya no existe (#41).
- Web: `legal.html` y `docs/fuentes.md` nombran el proxy de imágenes
  `images.weserv.nl` como tercero que recibe la dirección de la imagen y la IP
  de quien la carga (#46). Pruebas nuevas (`datos-honestos.test.js`) fijan que
  la web no presenta datos simulados como reales (#44) y que atribuye la fuente
  de las ofertas (#46).
- Precios en la app móvil: los campos decían «Precio en centavos», pero se
  interpretaban como pesos, y los diálogos de edición se precargaban en
  centavos. Editar un reporte o una alerta sin tocar el precio lo multiplicaba
  ×100, y escribir 129900 para $1,299 guardaba $129,900. Ahora todos los
  campos piden pesos (con hasta dos decimales, punto o coma) y se precargan
  en pesos.
- Los diálogos de alertas y favoritos liberaban sus controladores durante la
  animación de cierre; ahora son dueños de ellos (#51).
- Web: las pestañas se recorren con flechas, Home y End (antes solo la activa
  era alcanzable con teclado); el corazón de cada tarjeta expone su estado
  con `aria-pressed` y nombra el producto; los botones Guardados e Ingresa
  tienen nombre accesible en móvil; el texto secundario (`--muted`) sube a
  contraste AA. Lighthouse Accessibility pasa de 92 a 100 (#53).
- Web: Steam, Cyberpuerta y DDTech compartían la clave de tienda `tag` (se
  usaba el nombre del ícono como clave), así que se mostraban con el nombre de
  la primera registrada y se mezclaban al comparar. El feed y la API usan ahora
  un solo módulo, `js/dominio/tiendas.js` (#54).
- El sitio publicado ya no permite conexiones a `localhost` en su CSP: el
  deploy de Pages lo quita y falla si queda alguno (#54).
- Un documento mal formado en `alertas` o `favoritos` rompía toda la lista en
  la app; ahora se ignora y se registra, igual que en reportes y ofertas, con
  un lector común (`core/lectura_tolerante.dart`) (#51).
- Los `catch (_)` silenciosos de ajustes, conectividad y voz registran el tipo
  de error sin datos personales (`core/registro.dart`) (#51).
- Editar un reporte o enviarlo por WhatsApp lanzaba «A TextEditingController
  was used after being disposed» al cerrar el diálogo; los diálogos ahora son
  dueños de sus controladores (#51).

### Cambiado

- D-17: la foto del reporte ahora se guarda en la nube, en Firestore
  (`fotos/{reporteId}`: JPEG reducido en base64 con `uid`, `datos`, `tipo` y
  `creado`), y solo su dueño la ve; reemplaza a D-13 (solo en el teléfono) y
  sigue sin usar Firebase Storage. La app reduce la foto (1024 px, calidad 60)
  y rechaza la que pese más de 300 000 bytes con «La foto pesa demasiado;
  acércate más o elige otra». El reporte lleva `con_foto` (opcional); se crea
  primero el reporte y luego la foto, y si la foto falla el reporte se
  conserva y se avisa cómo reintentar. Al editar se puede cambiar, quitar o
  (en reportes anteriores con foto solo local) subir la foto; al borrar el
  reporte se borra también su foto. Las reglas de Firestore suman `fotos` y
  `con_foto` (13 pruebas nuevas en el emulador, C-23): hay que volver a
  publicarlas antes de usar el APK nuevo (`docs/tareas-consola.md`, tarea 1,
  tercera ronda). Los textos de la app, el aviso de privacidad, `legal.html`
  y la documentación ya no dicen que la foto se queda solo en el teléfono.

- Documentación: el cron solo regenera `ofertas.json` e `historial.json`; no
  escribe en Firestore ni evalúa alertas (A-06, A-03 queda pendiente). La CSP
  de la web y la diferencia entre alertas de la API (exigen correo verificado)
  y de la app (no lo exigen) quedan descritas tal como son. La evidencia de
  Firestore ya no publica el correo ni el UID de la cuenta editora.
- El analizador de Flutter corre en modo estricto (`strict-casts`,
  `strict-inference`, `strict-raw-types`, C-17) y se quitan los 25
  `// ignore: deprecated_member_use` que estaban sobre el `import` de
  material y no silenciaban nada (#51).
- Estructura de Flutter (#51): `busqueda_page.dart` pasa a `lib/busqueda/` y
  se divide en widgets (872 → 331 líneas); `reportes_page.dart` se divide en
  formulario, tarjeta, aviso y diálogos (876 → 451); el flujo de permisos sale
  a `capacidades/flujo_permiso.dart`; `lector_qr_page.dart` pasa a
  `capacidades/`; `nivelacion_t3` sale de `lib/` a `test/nivelacion_t3/`;
  las listas de reportes, favoritos, alertas y ofertas se construyen de forma
  perezosa (`SliverList.builder`).
- Móvil: la foto del reporte ya no se sube; se guarda solo en el teléfono
  (D-13). El proyecto `offer-tracker-10c` no tiene bucket de Storage y
  crearlo exige el plan Blaze, así que un reporte con foto fallaba por
  completo. «Tomar foto» y «Elegir de galería» siguen (P1): la foto validada
  y reducida se copia a `fotos_reportes/{uid}/{id}.jpg` en el directorio
  privado de la app (ruta armada solo con ids validados), se borra con el
  reporte y «Ver foto» solo aparece si el archivo está en ese teléfono. Se
  quitan `firebase_storage`, `storage.rules` y sus pruebas, y el emulador de
  Storage; se agrega `path_provider` como dependencia directa. Las reglas de
  Firestore ya no aceptan `foto_url` en reportes; un reporte viejo se sigue
  leyendo y al editarlo la app borra ese campo. Hay que volver a publicar las
  reglas (`firebase deploy --only firestore:rules`).
- Documentación al día con el código (2026-12-07). Totales de pruebas
  corridos de nuevo y concentrados en `docs/pruebas.md` (Flutter 293, reglas
  33, API 180, feed 15, web 226); `SECURITY.md`, `docs/estado.md` y
  `docs/dependencias.md` remiten ahí. Corregido: la web publicada sí usa la
  API para la sesión (D-11) y lee las ofertas de `ofertas.json` (D-14); ya no
  hay «caché de 6 horas» (I-03, R-01 y arquitectura: cron cada 30 min, timer
  del servidor cada 30 min y relectura por fecha de modificación); el
  diagrama de arquitectura (la API lee `ofertas.json`, la web entra por
  `/api/auth`, la llave es archivo, FCM y `dispositivos/{uid}`); la URL de
  producción en la instalación limpia; el orden de carga de la web
  (`js/main.mjs`, C-13) en el checklist y en `apps/web/docs`; `check.sh` sí
  corre las pruebas web; `apps/web/docs/api.md` describe `ofertas.json`,
  `historial.json` y la API reales; D-06 sin Google, D-02 con la web aparte,
  P-01 con Inicio y M-03 sin estado «atendida» (notas fechadas); la web ya no
  está fuera de alcance en el PRD; las miniaturas pasan por
  `images.weserv.nl`; los avisos push son solo de Android (iOS sin
  configurar) y la web solo avisa con la página abierta; la app no tiene
  modo invitado ni botón para borrar la cuenta (expediente de tienda,
  política de privacidad y arquitectura); el token de FCM en la política y
  el formulario de datos; las plantillas de correo dicen «guardar reportes y
  alertas»; los flujos programados corren desde la rama por defecto, que es
  `dev`; publishers verificados en pub.dev y paquetes que faltaban
  (`speech_to_text`, `timezone`, `dotenv`); `docs/qa.md` queda como
  histórico y remite a `apps/web/docs/smoke.md`; `estilos.css` ya no se cita;
  el comentario de `apps/web/js/config.js` ya no dice que las búsquedas usan
  `/api/productos`.
- Documentación de la rúbrica (2026-12-09): el README reemplaza los roles de la
  etapa web por la tabla de integrantes y una tabla de responsables por
  capacidad (F1 a F7, S1 a S8, P1 a P3, O1, O2, O6, O7, O10, API y documentación)
  con rutas y commits o PR de evidencia, derivada del historial y pendiente de
  confirmación del equipo; suma la sección «Instalar el APK» (Release más
  reciente y desinstalar versiones con otra firma). `docs/ia/bitacora.md`
  agrega las entregas asistidas por IA del 2026-12-05 al 2026-12-09 con su
  declaración y la nota de que cada integrante confirma las suyas.
  `docs/planeacion/README.md` apunta a la tabla real del README y agrega notas
  fechadas sobre los roles, los hitos y la foto.

### Quitado

- App móvil (#108, D-16): «Ordenar por cercanía» en la ficha y
  `ServicioCercania`. Usaba coordenadas inventadas de tiendas en Morelia; la
  ubicación (P2) se sigue usando solo en Reportes.

## [1.3.0] - 2026-12-04

### Seguridad

- Validación de fotos por **magic bytes** (JPEG/PNG/WebP) y tamaño (≤5 MB)
  antes de subirlas; se envía el `contentType` real detectado y se rechaza
  cualquier archivo que solo pretenda ser imagen por la extensión.
- La API exige `https` y longitud máxima en `enlace` e `img` de las ofertas.
- La web descarta ítems inválidos del feed y ya no manda URLs no-https al
  proxy de imágenes.
- Pruebas de `storage.rules` (dueño, tamaño, contentType y sesión anónima) y
  prueba que documenta el hueco de bytes arbitrarios con contentType falso.
- Documentado el riesgo de `foto_url` (URL con token) en `SECURITY.md`.

## [1.2.0] - 2026-12-04

### Agregado

- Validación compartida entre web y API (`js/dominio/validacion.js`) y réplica
  en Flutter (`lib/core/validacion.dart`): longitudes, formato de correo,
  contraseña, producto, tienda, descripción, zona, moneda y precio.
- Pruebas de paridad de validación, regresiones de arranque web y casos borde
  documentados de las reglas de Firestore.
- Un punto de entrada ES module para la web (`js/main.mjs`) sin bundler.
- Formato de precio/fecha común en móvil (`lib/core/formato.dart`).
- `BusquedaController`: debounce, caché offline, orden y consulta fuera de la pantalla.

### Corregido

- `ReferenceError` al abrir la cuenta sin sesión y al abrir la ficha desde
  favoritos en la web.
- Escape de fechas del historial, lookups con `Map`/`CSS.escape` y tope del
  scroll infinito.
- El service worker ya no cachea `/api/` ni peticiones con `Authorization`.
- El lector QR hacía doble `pop` y podía cerrar la pantalla de reportes.
- Los controladores móviles validan aunque la vista omita el formulario; el
  interruptor de alertas espera el resultado y se liberan controladores de
  diálogos.
- La confirmación “PIN” falsa se sustituyó por una confirmación honesta; la
  biometría protege también editar y borrar reportes cuando está disponible.
- La app ya no muestra la pantalla demo de nivelación en la navegación.

### Cambiado

- Se retiró la dependencia `cors` de la API (el CORS es propio).
- Contraseña móvil alineada con la política de 10–64 caracteres.

## [1.1.0] - 2026-11-28

### Agregado

- Autenticación con Firebase Auth (registro, inicio, cierre, persistencia y
  recuperación de contraseña) y verificación de token en Express.
- Colecciones en Cloud Firestore con reglas de mínimo privilegio: `ofertas`,
  `reportes`, `alertas` y `favoritos` sincronizados por usuario.
- Capacidades del dispositivo detrás de interfaces: cámara/galería (P1),
  ubicación aproximada y zona manual (P2), notificaciones locales (P3),
  biometría (O1), lector QR (O2), WhatsApp (O7) y compartir (O10).
- Modo sin conexión con caché local, búsqueda por voz, ordenamiento de ofertas,
  onboarding de tres pasos, modo oscuro persistente y gráfica animada de 30 días.
- Documentación de planeación, permisos, auditoría de dependencias, pruebas,
  distribución (APK/AAB release firmados) y bitácora de IA.

### Corregido

- Cuatro estados explícitos (carga, datos, vacío y error con reintento) en todas
  las pantallas remotas (F6) y confirmación antes de quitar favoritos (US-06).
- Contraste de textos e iconos en modo oscuro en Inicio, Búsqueda y Ficha.

## [1.0.0] - 2026-11-12

### Agregado

- Base del repositorio con `.gitignore`, README del equipo, `AGENTS.md` y
  checklist de entrega.
- App web con catálogo, búsqueda y comparación de ofertas entre tiendas.
- Manifest de la aplicación y favicon vectorial de Cazaofertas.
- Enlace «Saltar al contenido» y etiquetas `aria-label` en botones de icono.
- Plantillas de issue y de pull request para el trabajo del equipo.
- Documento de equipo con roles, aprobaciones y bloques de trabajo por semana.
- Scripts de verificación del proyecto, del hook pre-commit y de enlaces
  internos.
- App móvil Flutter con búsqueda, ajustes y notificaciones locales.
- API en Node + Express con catálogo, historial y alertas simuladas.

### Corregido

- Orden de carga de scripts: `iconos.js`, `datos.js` y `app.js`.
- Idioma, título y descripción de la página de la app web.
- Política de ramas: una rama por tema desde `dev` y PR aprobado por otra
  persona.
