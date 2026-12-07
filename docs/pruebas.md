# Reporte de pruebas (docs/pruebas.md)

Última ejecución: 2026-12-06 · rama `fix/web-iconos`.
Cobertura previa de Firebase: `docs/evidencias/firebase/README.md`.

## Comandos y resultado

| Comando | Dónde | Resultado |
| --- | --- | --- |
| `flutter analyze` | `apps/mobile` | `No issues found!` (0 avisos) con `strict-casts`, `strict-inference` y `strict-raw-types` (C-17) |
| `flutter test` | `apps/mobile` | 202 pruebas, 202 en verde |
| `npm run test:emulador` (levanta los emuladores de Firestore y Storage y corre las pruebas; requiere Java 21) | `apps/mobile/rules-tests` | 37 pruebas de reglas (29 Firestore + 8 Storage). También corre en CI, job `reglas` |
| `node --test test/*.test.js` | `apps/api` | 102 pruebas, 102 en verde; `check.sh` las repite con un ambiente hostil (`PRECIOS_PROVEEDOR`, `ALERTAS_DB`, `RATE_LIMIT_*`, `NODE_ENV=production`…) y siguen en verde (#52) |
| `node --test` | `apps/web` | 186 pruebas, 186 en verde |
| `npm run check` | `apps/web` | `node --check` de todos los scripts de `js/` y `sw.js` (una prueba exige que la lista esté completa) |
| `flutter build apk --debug` | `apps/mobile` | APK generado |
| `./scripts/check.sh` | raíz | `OK`: format, analyze, Flutter, API y web |

## Pruebas automatizadas de esta entrega

| Archivo | Qué cubre |
| --- | --- |
| `test/sesion/auth_controller_test.dart` | Validación de correo, contraseña y nombre: si el dato es inválido no se llama a Firebase. El login acepta más de 64 caracteres; «olvidé» con un correo que Firebase rechaza dice «correo válido»; un error que no es de Firebase deja un mensaje y no la pantalla trabada; el registro deja un aviso distinto si el correo de verificación no salió. |
| `test/sesion/firebase_errores_test.dart` | Cada código de Firebase Auth se convierte en la falla del dominio correcta. |
| `test/sesion/puerta_sesion_test.dart` | Registro que llega al inicio, sesión guardada que entra sin login y credenciales incorrectas que se avisan sin salir de la pantalla. |
| `test/nube/ofertas_nube_controller_test.dart` | `permission-denied` con mensaje de rol, traducción de códigos, y alta de oferta ordenada por producto. |
| `test/core/lectura_tolerante_test.dart` | Un documento de Firestore mal formado (alertas, favoritos, reportes u ofertas) se ignora sin romper la lista, y el registro no incluye su id ni su contenido (#51). |
| `test/accesibilidad_test.dart` | Guías de Flutter (`androidTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`) en Inicio, Buscar con resultados, Favoritos, Alertas, Cuenta, Ficha, Reportes y Ajustes, en tema claro y oscuro; las tarjetas tocables se anuncian como botón (#53). Sin los arreglos fallan 11 de 14. |
| `test/android_manifest_test.dart` | El manifest declara exactamente los 6 permisos documentados, ninguno de la lista prohibida, y ubicación y micrófono como hardware opcional (#41). La lista fusionada del APK release está en `docs/permisos.md` §5. |
| `test/core/registro_test.dart` | Los fallos se registran con contexto y tipo, nunca con el mensaje del error (#51). |
| `test/nube/firestore_repositorios_test.dart` | #52, con `fake_cloud_firestore` (C-19): los repositorios de ofertas, reportes, alertas y favoritos guardan exactamente el mapa del modelo; listan solo lo del dueño, del más nuevo al más viejo y sin documentos mal formados; actualizar un documento borrado falla en vez de recrearlo; los rechazos de Firestore llegan al controlador y en ofertas se traducen a `PermisoNube`/`ConexionNube`. |
| `test/sesion/firebase_auth_flujos_test.dart` | #52: iniciar sesión guarda el uid en el almacén seguro (y no lo guarda si falla); registrar crea el perfil `{correo, nombre}`, pone el nombre y envía la verificación; si el perfil no se guarda, borra la cuenta recién creada; si el correo de verificación falla, el registro sigue; comprobar la verificación fuerza un token nuevo solo cuando el correo ya está verificado. |
| `test/notificaciones/servicio_notificaciones_test.dart` | #52: se inicializa una vez y sin pedir permisos al arrancar (y se reintenta si falla); el recordatorio usa la demora pedida y alarma inexacta (sin `SCHEDULE_EXACT_ALARM`); el diario se repite a la hora pedida y empieza mañana si la hora ya pasó; cancelar quita ambos. |
| `test/inicio/inicio_page_test.dart` y `test/navegacion/app_shell_test.dart` | #52: cada acción de Inicio lleva a su destino (categorías con su término, alertas, buscar), también sin los callbacks opcionales; AppShell muestra cinco pestañas sin reportes, cada una abre su página, una categoría abre Buscar con el término y «Mis alertas» abre Alertas con el repositorio inyectado. |
| `test/capacidades/lector_qr_page_test.dart` | #52: el lector entrega solo el primer código válido de cada captura, normalizado, y nada si ninguno sirve (sin cámara: se llama al `onDetect`). |
| `apps/web/tests/accion.test.js` | Página `accion.html`: lee solo `mode` y `oobCode`; restablecer comprueba el código, muestra el correo y pide en español; aplica la política de la app (corta, sin mayúscula, con el correo, no coinciden) sin llamar a Firebase; guarda una válida; enlace vencido o usado, sin red o sin configuración; verificar y recuperar correo; el HTML tiene cada elemento que usa el script, no tiene scripts en línea ni `referrer`, y el despliegue de Pages publica cada página HTML. 15 pruebas. |
| `apps/web/tests/config.test.js` | La web publicada apunta a `https://cazaofertas.duckdns.org` sin barra final, la CSP de `index.html` lo permite en `connect-src` y el despliegue de Pages no lo quita (D-11), y `salud-api.yml` vigila esa misma URL de forma programada y con permisos de solo lectura. 4 pruebas, en rojo antes de cada cambio. |
| `apps/web/tests/auth-flujos.test.js` | `js/auth.js` con fetch y localStorage falsos: códigos de Firebase con « : detalle»; registro que valida la contraseña contra el correo y avisa si la verificación no salió; login con contraseña de más de 64 caracteres que lee `emailVerified` del perfil; «olvidé» neutro solo para `EMAIL_NOT_FOUND` y `USER_DISABLED`; sin red la sesión vencida se conserva y con token revocado se cierra; cerrar sesión con la API revoca con un token renovado. «Mantener sesión iniciada»: sin marcar la sesión vive en `sessionStorage`, marcada en `localStorage`, al renovar no cambia de lugar, una sesión vieja sin la marca pasa a `sessionStorage` y cerrar sesión borra las dos. 21 pruebas. |
| `apps/api/test/authRutas.test.js` | Puente de autenticación: además de lo anterior, códigos con detalle conservan 429/400, el registro informa `verificacionEnviada`, el login acepta contraseñas largas y refleja el correo verificado, `/yo` lee el perfil (y usa el token si Firebase no responde), y `/recuperar` responde 503/429 en vez de un falso «enviado». 10 pruebas nuevas, 7 en rojo antes del cambio. Inyecta `guardarPerfil: null` para no depender de `ALERTAS_DB` (#103). |
| `apps/api/test/perfilesUsuario.test.js` | #103 con un Firestore falso: el documento `usuarios/{uid}` tiene exactamente las claves de `firestore.rules` (leídas del archivo); el nombre se recorta a 60 sin partir emojis y sin controles; correo o uid inválidos no se escriben; `create` no pisa un perfil existente; sin `ALERTAS_DB=firestore` no conecta y con ella conecta una vez, en el primer uso. Por HTTP: el registro crea el perfil del `localId`; si guardarlo falla o tarda, responde 201 con el mismo cuerpo y el log no lleva correo ni uid; el login crea el perfil que falta con el `displayName` (o vacío), no pisa uno existente y entrega la sesión aunque falle. 17 pruebas, en rojo antes del cambio (6 de las rutas con el módulo ya creado). |
| `apps/web/tests/sw.test.js` | #52: el service worker en un contexto aislado. El precache incluye todo lo que carga `index.html` (antes faltaban `js/main.mjs` y `js/dominio/*`) y nada inexistente; install guarda solo respuestas 200 y tolera fallos; activate borra solo cachés viejas; no intercepta POST, otro origen, `/api/` ni peticiones con `Authorization`; navegación sin red sirve `index.html`; red primero sin pisar la copia buena con un error; tipografías caché primero. |
| `apps/web/tests/api.test.js` | #52: sin URL no hay `CazaApi`; la consulta va codificada y con tiempo límite; las ofertas se agrupan por producto, se completan con el catálogo y registran tiendas nuevas; ítems inválidos se omiten; errores HTTP y respuestas sin `ofertas` lanzan con mensaje exacto. |
| `apps/web/tests/componentes.test.js` | #52: `crearImagen` escapa URL y texto; respaldo de imágenes rotas (una vez, con ícono); carga diferida; trampa de foco de la ficha (Tab y Shift+Tab dan la vuelta, al cerrar vuelve el foco). |
| `apps/web/tests/cuentas.test.js` (#52) | Además: guardar y leer con la misma clave, sin almacenamiento, `esFavorito`, pausar conserva el aviso y reactivar lo reinicia, `eliminarAlerta` sin mutar. |
| `apps/web/tests/pwa-app.test.js` | #52: registro del service worker (sin soporte, sin HTTPS, fallo, recarga única al actualizar) y enlaces de `app.js` (pestañas, Perfil sin sesión abre login y deja la vista pendiente, avatar, guardados, salir, permiso de avisos). Al arrancar pinta primero los íconos fijos de `index.html` (regresión del refactor `19e1463`). |
| `test/core/app_check_test.dart` | En release App Check usa Play Integrity y DeviceCheck; en depuración, los proveedores de depuración; si la activación falla, la app arranca igual (#39). |
| `test/core/api_url_test.dart` | `resolverUrlApi`: release sin `API_BASE_URL` usa el servidor de producción y depuración usa localhost; una URL https definida se respeta; http solo para localhost o el emulador en depuración; un texto sin anfitrión se descarta sin tumbar el arranque (D-11). 5 pruebas, en rojo antes del cambio. |
| `apps/web/tests/accesibilidad.test.js` | Pestañas con flechas, Home y End (patrón ARIA); corazón con `aria-pressed`; tarjeta sin `aria-label` que contradiga su texto; imagen decorativa con `alt=""`; botones del encabezado con nombre en móvil; contraste AA de `--muted` (#53); marca del riel enlazada al inicio con nombre accesible; cada `data-icono` de `index.html` existe en `iconos.js`; el subtítulo comparte la sangría del título. Lighthouse Accessibility local: 100 (antes 92 en el sitio publicado). |
| `apps/web/tests/datos-honestos.test.js` | La web no presenta datos simulados como reales: oferta real sin porcentaje de baja, ninguna pantalla usa la curva de historial simulada, sin «envío gratis» cuando no hay dato y textos de avisos honestos (#44). Atribución a Promodescuentos, el proxy `images.weserv.nl` nombrado en `legal.html` y el cron identificado como el proyecto (#46). |
| `apps/web/tests/tiendas.test.js` | Un solo mapeo de tiendas para feed y API: claves estables sin acentos ni símbolos, cada tienda desconocida con su propia clave e ícono aparte (#54). |
| `test/core/formato_test.dart`, `test/alertas/alertas_page_test.dart` y pruebas nuevas de favoritos y reportes | Los precios se escriben en pesos (con punto o coma decimal); editar sin tocar el precio lo conserva; los diálogos de alertas y favoritos no usan controladores liberados. |
| `test/ayudas/fakes_firebase.dart` | Dobles de `AuthRepository` y `RepositorioOfertasNube` para no depender de la red. |
| `rules-tests/firestore.rules.test.js` | Cuenta normal: lee pero no escribe. Editor: escribe ofertas válidas. Nadie borra. Perfil limitado a `correo` y `nombre`. El dueño hace CRUD de su reporte; otra cuenta no puede leerlo, editarlo ni borrarlo. Sin correo verificado no se crean ni editan reportes (#39). Nadie cambia el `uid` de reportes, alertas o favoritos, ni escribe en `editores` o en perfiles ajenos (#49). Una alerta creada por la API con su mapeo real se puede pausar y borrar desde la app; con campos extra ya no (#67). Límites de C-18: textos fuera de rango, precio sobre el máximo, coordenadas fuera de rango, `creado` sin formato ISO y `foto_url` que no sea la ruta propia se rechazan, y los valores en el límite pasan; un reporte anterior a #49 se edita conservando su enlace. |
| `test/capacidades/capacidades_test.dart` | Estados del permiso, normalización y validación del QR, URL `wa.me` sin permisos y negación permanente con alternativa. |
| `test/reportes/reportes_controller_test.dart` | Validación del formulario, subida de foto, guardado con ubicación, mensaje de `permission-denied` y borrado de reporte con su foto. `foto_url` guarda la ruta en Storage (nunca un enlace con token), editar un reporte viejo sustituye el enlace y la foto se descarga con la sesión; si falla, devuelve null (#49). |
| `test/reportes/reportes_page_test.dart` | Formulario con todos los botones de capacidad; diálogo de permiso bloqueado con «Abrir ajustes» y alternativa de galería; aviso de correo sin verificar con «Guardar» desactivado y botones de reenviar y comprobar (#39); editar un reporte y enviarlo por WhatsApp sin usar un `TextEditingController` liberado (#51); «Ver foto» solo con foto, la muestra descargada con la sesión y explica si falla (#49). |
| `test/integracion/flujo_principal_test.dart` | Integración del flujo principal: iniciar sesión → publicar reporte con foto y ubicación → listar con el uid correcto. |
| `test/busqueda/repositorio_con_cache_test.dart` | El último resultado se guarda y se devuelve si la red falla; sin caché se propaga el error. |
| `test/busqueda/busqueda_offline_test.dart` | Sin conexión aparece el aviso y la lista guardada, con botón de reintento (F7). |
| `scripts/actualizar-ofertas.test.mjs` | Normalizador del feed (límite, formatos de precio, imágenes inseguras, fechas inválidas) e historial: un punto por día, máximo 60, y lo nuevo se **escribe en el archivo** (antes solo se revisaba el valor devuelto y el archivo dejó de actualizarse). 14 pruebas. |
| `apps/api/test/alertasFirestore.test.js` | #67 por HTTP con un Firestore falso: el documento tiene exactamente los campos que permite `firestore.rules` (leídos del archivo), la respuesta 201 llega solo después de que Firestore confirma, si falla responde 503 sin dejar alerta, la lista sale de Firestore (incluidas las de la app, sin las de otra cuenta ni las mal formadas), el tope por usuario cuenta en Firestore y solo se acepta MXN (M-07). |
| `apps/api/test/alertasRepositorio.test.js` | Mapeo entre la alerta de la API y el documento de la app; guardar y listar en Firestore; si Firestore o el archivo fallan, la alerta no se crea. |
| `apps/api/test/firebaseAdmin.test.js` | Con el SDK real (firebase-admin 14) y una cuenta de servicio falsa generada en la prueba: la verificación de tokens se configura, auth y Firestore comparten una sola app y una credencial vacía o inválida da `CONFIG`. Antes, `admin.credential.cert` ya no existía y toda petición con token respondía 500. |
| `apps/api/test/firebaseCredencial.test.js` | La cuenta de servicio se lee de `FIREBASE_SERVICE_ACCOUNT_FILE` o, sin él, de `FIREBASE_SERVICE_ACCOUNT_JSON`; un archivo que no existe da `CONFIG` sin mostrar la ruta y definir las dos variables también da `CONFIG`. 4 pruebas, en rojo antes del cambio. |
| `apps/api/test/despliegue.test.js` | `Dockerfile` con imagen fijada por digest, usuario `node`, `npm ci --omit=dev` y chequeo de salud; `Dockerfile.dockerignore` es una lista blanca (sin `.env`, llaves ni pruebas) y cada `require` que sale de `apps/api/src` (la validación de `apps/web`) está copiado y permitido; el Compose del servidor no publica puertos, es de solo lectura, sin capacidades, con límite de memoria, `TRUST_PROXY=1` y la llave como archivo (nunca `FIREBASE_SERVICE_ACCOUNT_JSON`); git ignora `secretos/` y `datos/` (D-11). 5 pruebas, en rojo antes del cambio; la del `require` se agregó cuando la primera imagen no arrancó en el servidor por faltarle esa validación. |
| `apps/api/test/proveedorPrecios.test.js` | F3: sin URL usa respaldo, con URL envía credencial y valida, rechaza ofertas inválidas y avisa si el proveedor falla. Con el JSON de Promodescuentos solo devuelve lo que coincide con la búsqueda (antes rellenaba con otras ofertas). Cada caso fija el formato del proveedor: antes tres fallaban si el ambiente tenía `PRECIOS_PROVEEDOR=promodescuentos` (#52). |
| `apps/api/test/apiIntegracion.test.js` | S4: sin token responde 401 y las alertas se filtran por el uid del token (con una alerta ajena ya guardada que no debe salir). Límites y repositorio explícitos (#52). |
| `apps/api/test/autenticacion.test.js` | #52: el middleware deja pasar un `Bearer` válido con la identidad verificada; sin cabecera, con otro esquema o sin token responde 401 sin llamar al verificador; token vencido o revocado, 401; sin credencial del servidor, 500 sin detalles; errores de red de Firebase, 503. `verificarConFirebase` revisa la revocación y solo expone uid, correo y verificación; `revocarTokens` no llama a Firebase sin uid. |
| `test/ficha/detalle_oferta_page_test.dart` | Ficha con comparativa y acción de reportar. Sin historial real no dibuja gráfica ni dice «bajó»; con historial real dibuja la gráfica y resume mínimo y máximo; el orden por cercanía aclara que las ubicaciones son de ejemplo. |
| `test/busqueda/lista_ofertas_test.dart` | Cada tarjeta muestra el producto, la etiqueta es «MÁS BARATA» (no «MEJOR») y el catálogo de ejemplo de la API se avisa. |
| `test/repositorio_productos_test.dart` | Cliente HTTP de búsqueda: codifica la consulta, conserva precio, moneda, fecha e imagen, lee el nombre del producto, marca las ofertas del catálogo de ejemplo y rechaza errores HTTP u ofertas incompletas. |
| `test/onboarding/onboarding_test.dart` | Tres pasos del onboarding y marca de «ya visto». |
| `test/alertas/alertas_controller_test.dart` | Alta, edición, pausa y baja de alertas/búsquedas guardadas con repositorio falso. Usa la primera ranura libre `{uid}_n` y reutiliza las borradas; con 50 no intenta crear otra; sin correo verificado no crea ni edita y explica cómo verificar (C-21). |
| `test/busqueda/servicio_cercania_test.dart` | Orden por cercanía usando la ubicación, sin mutar la lista original. |
| `test/busqueda/servicio_voz_test.dart` | Voz→texto con servicio disponible y sin micrófono. |
| `test/diseno/tema_app_test.dart` | Tema claro/oscuro y persistencia de la preferencia. |
| `test/favoritos/favoritos_controller_test.dart` | Validación, guardado, alternancia, aislamiento por `uid` y recuperación tras error en Favoritos. |
| `test/favoritos/favoritos_page_test.dart` | Cuatro estados de `FavoritosPage` (carga, error con reintento, vacío y datos con confirmación al quitar) y acciones rápidas de `InicioPage`. |
| `test/core/validacion_test.dart` | Límites de nombre, correo, contraseña, producto, tienda, descripción, zona y precio; formato de moneda y fecha. |
| `test/core/controladores_validacion_test.dart` | Los controladores de reportes, favoritos y alertas validan antes de llamar al repositorio. |
| `test/busqueda/busqueda_controller_test.dart` | Recorte de consulta, orden por precio/tienda, caché offline y limpieza del estado de búsqueda. |
| `apps/web/tests/cuentas.test.js` | Almacenamiento defensivo (JSON nulo, cuota llena), tope de 100 alertas y operaciones sin mutar. |
| `apps/web/tests/regresiones.test.js` | Los dos `ReferenceError` de arranque, el bypass de caché del service worker y el único módulo de entrada. |
| `apps/api/test/validacion.test.js` | Paridad de la validación compartida con la web, incluida la regla de no contener el correo y las URLs https. |
| `test/core/validacion_imagen_test.dart` | Firma real de JPEG/PNG/WebP, poliglota, ZIP/SVG/PDF, vacío, truncado y exceso de 5 MB. |
| `rules-tests/storage.rules.test.js` | Dueño, tamaño >5 MB, contentType no-imagen, uid ajeno, anónimo, subida sin correo verificado (#39) y el hueco documentado de bytes arbitrarios. |

## Prueba manual en dispositivo

Las capturas y el detalle están en `docs/evidencias/firebase/README.md`:
registro, inicio de sesión, sesión que se conserva al reiniciar la app, perfil
`usuarios/{uid}`, intento rechazado de una cuenta sin rol y escritura aceptada
al agregar el UID a `editores/{uid}`.

## Cómo reproducir

```bash
./scripts/check.sh

# Reglas: firebase-tools va fijado en rules-tests/package.json (no hace falta
# instalarlo global). Requiere Java 21.
cd apps/mobile/rules-tests
npm ci
npm run test:emulador
```
