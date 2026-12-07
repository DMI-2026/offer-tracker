# Permisos y privacidad (docs/permisos.md)

> Inventario de capacidades del dispositivo para H6. Última revisión: 2026-12-07.
> Regla general: cada permiso se pide **en contexto**, justo antes de la acción,
> con un diálogo que explica qué se usa, para qué y qué pasa si se niega.
> Si se niega, la app sigue siendo usable con una alternativa.

## 1. Tabla de permisos y capacidades

| Capacidad | Permiso Android (tipo) | Clave iOS | Historia de usuario | Momento de la solicitud | Si se niega | Dato, finalidad y retención | Evidencia (3 estados) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **P1** Cámara | `CAMERA` (ejecución) | `NSCameraUsageDescription` | US-09: fotografiar el producto de un reporte | Al tocar «Tomar foto» en Reportar oferta, tras el diálogo «Usar la cámara» | Se continúa sin foto o se elige de galería | Imagen reducida a 1200 px / calidad 70; se guarda **solo en el teléfono**, en el directorio privado de la app (`fotos_reportes/{uid}/{id}.jpg`, D-13); nunca se sube; se borra con el reporte o al desinstalar | Capturas pendientes en dispositivo físico |
| **P1** Galería | Sin permiso de almacenamiento (selector del sistema) | `NSPhotoLibraryUsageDescription` | US-09: elegir una foto ya guardada | Al tocar «Elegir de galería» | Se continúa sin foto | Misma finalidad, almacenamiento local y retención que la cámara | Capturas pendientes |
| **P2** Ubicación en primer foreground | `ACCESS_COARSE_LOCATION` (ejecución) | `NSLocationWhenInUseUsageDescription` | US-10: ubicar la tienda del reporte (único uso: la cercanía de tiendas se quitó, D-16) | Al tocar «Usar mi ubicación», tras el diálogo «Usar tu ubicación» si el permiso aún no está concedido; la zona pasa a «Cercana a mi ubicación» | Se elige una zona manual (Centro, Norte, Sur, Oriente, Poniente); elegirla descarta la ubicación | Coordenadas redondeadas a 3 decimales (~110 m, `ReportesController`), nunca con precisión de metros; las reglas exigen que estén en rango (C-18); se eliminan con el reporte | Capturas pendientes en dispositivo físico |
| **P3** Notificaciones (locales y push) | `POST_NOTIFICATIONS` (ejecución, Android 13+) y `RECEIVE_BOOT_COMPLETED` (instalación, para reprogramar el recordatorio tras reiniciar) | Autorización en ejecución (sin push: la app no tiene configuración de Firebase para iOS ni APNs; D-15) | US-11: aviso push en Android cuando una oferta del día llega al precio objetivo de una alerta (revisado cada 30 min por la API) y recordatorio diario local a las 9:00 | Al crear una alerta (una vez por sesión, «Avisos de precio») o al activar «Avisos de precio» o «Recordatorio de precios» en Ajustes, siempre tras el diálogo explicativo; nunca al arrancar | Sin avisos ni recordatorio; las alertas siguen guardadas y se revisan en la app; se puede reintentar desde Alertas o Ajustes | Recordatorio: preferencia local, no se sube. Avisos: el token de FCM del teléfono se guarda en `dispositivos/{uid}` (solo el dueño y la API lo leen) y se borra al cerrar sesión, al apagar los avisos o si FCM lo invalida | Pendiente en dispositivo físico |
| **O1** Biometría | `USE_BIOMETRIC` (instalación) | `NSFaceIDUsageDescription` | Confirmar guardar, editar o borrar un reporte | Al confirmar la acción, si el dispositivo la soporta **y** tiene una huella o rostro registrado (`getAvailableBiometrics`); `MainActivity` es `FlutterFragmentActivity`, que exige `local_auth` | Respaldo: al guardar, diálogo «¿Guardar este reporte?» con el resumen; editar y borrar ya tienen su diálogo; no hay PIN | No se guarda ningún dato biométrico | Capturas pendientes |
| **O2** Escáner QR/código | `CAMERA` (ejecución) | `NSCameraUsageDescription` | US-12: anotar el código del producto en un reporte | Al tocar «Escanear código» en el formulario, tras el diálogo «Usar la cámara para escanear» si el permiso no está concedido; si la cámara falla, mensaje en español con «Abrir ajustes» | Se escriben los datos a mano | El código se anota en la descripción del reporte («Código: …»), no en «Producto» | Capturas pendientes |
| **Voz** Búsqueda por voz | `RECORD_AUDIO` (ejecución) y la consulta `android.speech.RecognitionService` en `<queries>` (Android 11+) | `NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription` | Buscar un producto dictando (`es-MX`) | Al tocar el micrófono; mientras escucha dice «Escuchando…» | Se escribe el producto; sin servicio de voz: «La búsqueda por voz no está disponible en este teléfono» | El audio lo procesa el servicio de voz; no se almacena en la app | Pendiente |
| **O7** Contacto / WhatsApp | Sin permisos (`url_launcher` con `wa.me`) | Sin clave | US-13: enviar una oferta a un contacto | Al elegir «Enviar por WhatsApp» y escribir el número (a 10 dígitos se le antepone la lada 52) | Se usa «Compartir» del sistema | Teléfono escrito por el usuario; no se almacena | Capturas pendientes |
| **O10** Compartir | Sin permisos | Sin clave | US-13: compartir la comparación | Al elegir «Compartir» en un reporte | No aplica | Texto generado por la app; no se guarda | Capturas pendientes |

`ACCESS_FINE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, permisos de almacenamiento,
`READ_CONTACTS`, `CALL_PHONE`, `READ_SMS` y `QUERY_ALL_PACKAGES` **no se usan**.
O2 reutiliza la cámara de P1 y no suma un permiso nuevo. Desde D-13 la foto
de P1 no sale del teléfono: no hay Firebase Storage ni subida a ningún servidor. Las optativas elegidas
suman **O1 (2) + O2 (2) + O7 (1) + O10 (1) = 6 puntos**, con cuatro capacidades
distintas y ninguna de 3 puntos (no requiere aprobación extraordinaria).

## 2. Textos de propósito (en español, en la pantalla previa)

- Cámara: «Usamos la cámara sólo para tomar la foto del producto que estás
  reportando. La reducimos y se queda en tu teléfono: no se sube a ningún
  servidor. Si la niegas, puedes elegir una foto de la galería.» En iOS,
  `NSCameraUsageDescription` cubre la foto del reporte y el lector de códigos,
  y `NSPhotoLibraryUsageDescription` aclara que la foto se guarda en el
  teléfono.
- Ubicación: «Usamos tu ubicación aproximada sólo al registrar un reporte, para
  saber en qué zona está la tienda. No la guardamos con precisión de metros. Si
  la niegas, puedes elegir una zona de la lista.»
- Notificaciones, avisos de precio («Avisos de precio», al crear una alerta o
  en Ajustes): «Te avisamos cuando una oferta llegue a tu precio objetivo:
  cada 30 minutos revisamos las ofertas del día y, si alguna cuyo título
  contiene tu búsqueda cuesta lo mismo o menos que tu objetivo, te llega una
  notificación. Si dices que no, tus alertas siguen guardadas y puedes
  revisarlas en la app.» (`lib/notificaciones/dialogo_avisos.dart`).
- Notificaciones, recordatorio («Activar notificaciones», Ajustes): «Usamos
  las notificaciones para el recordatorio diario de las 9:00 y, si los
  activas, para los avisos de precio de tus alertas. Si dices que no, puedes
  seguir buscando precios y ver tus alertas dentro de la app.»
- Código: antes de abrir el lector, «Usamos la cámara sólo para leer el
  código de barras del producto y anotarlo en la descripción. No tomamos ni
  guardamos fotos. Si la niegas, puedes escribir los datos a mano.» Ya en el
  lector: «Apunta la cámara al código de barras del producto. El lector se
  cierra solo cuando encuentra un código válido.»

## 3. Tres estados y degradación

| Estado | Comportamiento esperado | Cómo se verifica |
| --- | --- | --- |
| Concedido | Se ejecuta la acción (foto / ubicación / notificación). | `EstadoPermiso.concedido` y captura de la acción. |
| Denegado | Aparece el diálogo de explicación; la app ofrece galería, zona manual o recordatorio dentro de la app. | Prueba de widget `reportes_page_test.dart`. |
| Denegado permanentemente | Diálogo «Permiso bloqueado» con botón «Abrir ajustes»; la alternativa sigue disponible. | Prueba de widget + captura en dispositivo. |
| Servicio del sistema apagado | Aviso «Ubicación desactivada» con «Abrir ajustes» y opción de elegir zona. | Captura en dispositivo con el GPS apagado. |

En la app, los estados se modelan con `enum EstadoPermiso` en
`lib/capacidades/estado_permiso.dart` y cada capacidad detrás de su interfaz en
`lib/capacidades/`. Las pruebas usan dobles en `test/capacidades/`.

## 4. Inventario de datos (S6)

| Dato | Finalidad | Retención | ¿Se sube a la nube? |
| --- | --- | --- | --- |
| Correo y nombre | Identificar la cuenta y el perfil | Mientras exista la cuenta | Sí, `usuarios/{uid}` (solo esos dos campos) |
| Foto del producto | Documentar el reporte de precio | Hasta que se borre el reporte o se desinstale la app | **No** (D-13). Se copia al directorio privado de la app (`fotos_reportes/{uid}/{id}.jpg`, ruta armada solo con ids validados); el documento `reportes/{id}` no lleva `foto_url`. «Ver foto» solo aparece si el archivo está en ese teléfono y nunca muestra fotos de otra cuenta. |
| Coordenada redondeada a 3 decimales / zona | Ubicar la tienda del reporte | Hasta que se borre el reporte | Sí, dentro del documento `reportes/{id}` |
| Precio, tienda, producto y descripción | Comparar ofertas | Hasta que se borre el reporte | Sí, `reportes/{id}` |
| Preferencia de recordatorio | Programar la notificación local | Hasta desinstalar o desactivar | No |
| Token de notificaciones (FCM) y plataforma | Enviar al teléfono los avisos de precio de las alertas | Hasta cerrar sesión, apagar los avisos o que FCM lo invalide | Sí, `dispositivos/{uid}` (solo el dueño y la API) |
| Preferencia «avisos apagados» | No volver a registrar el token si la persona apagó los avisos | Hasta desinstalar o volver a activarlos | No |
| Código de barras leído | Anotarlo en la descripción del reporte | Hasta que se borre el reporte | Sí, como texto de la descripción en `reportes/{id}` |

El aviso de privacidad simplificado está en Ajustes; la política pública se
documenta en `docs/distribucion/README.md`.

## 5. Manifiesto fusionado y reglas

- Revisar el manifiesto **del APK release**, no solo el del proyecto:

```bash
cd apps/mobile
flutter build apk --release
# resultado: build/app/outputs/flutter-apk/app-release.apk
# inspeccionar con: aapt2 dump permissions <apk> y aapt2 dump badging <apk>
```

- Permisos declarados por la app: `CAMERA`, `POST_NOTIFICATIONS`,
  `ACCESS_COARSE_LOCATION`, `USE_BIOMETRIC`, `RECORD_AUDIO` y
  `RECEIVE_BOOT_COMPLETED` (con los receptores `ScheduledNotificationReceiver`
  y `ScheduledNotificationBootReceiver`, #108), según los plugins
  vigentes (`image_picker`, `mobile_scanner`, `permission_handler`, `geolocator`,
  `flutter_local_notifications`, `local_auth`, `speech_to_text`).
  `firebase_messaging` no agrega permisos de ejecución: usa el mismo
  `POST_NOTIFICATIONS` de P3.
- Reglas de nube versionadas: `firestore.rules` (no hay reglas de Storage,
  D-13); publicar con `firebase deploy --only firestore:rules`.
- Resultado de la revisión del manifiesto fusionado (2026-12-05, APK release
  firmado con un keystore temporal que no se sube; `versionName` 1.0.0,
  `minSdk` 24, `targetSdk` 36), con `aapt2 dump permissions`:

| Permiso | Origen | Tipo | Nota |
| --- | --- | --- | --- |
| `INTERNET` | Manifest de la app (también Firebase Auth) | Normal | Firebase y feed |
| `POST_NOTIFICATIONS` | Manifest de la app | Ejecución | P3 |
| `CAMERA` | Manifest de la app | Ejecución | P1 y O2 |
| `ACCESS_COARSE_LOCATION` | Manifest de la app | Ejecución | P2 |
| `USE_BIOMETRIC` | Manifest de la app | Normal | O1 |
| `RECORD_AUDIO` | Manifest de la app | Ejecución | Búsqueda por voz |
| `RECEIVE_BOOT_COMPLETED` | Manifest de la app (agregado el 2026-12-07, #108; falta repetir `aapt2` con un release nuevo) | Normal | P3: reprogramar el recordatorio tras reiniciar |
| `ACCESS_NETWORK_STATE` | `connectivity_plus` (también Firebase Auth) | Normal | Aviso sin conexión |
| `VIBRATE` | `flutter_local_notifications` | Normal | Vibración del aviso |
| `USE_FINGERPRINT` | `androidx.biometric` 1.1.0 | Normal | Equivalente antiguo de `USE_BIOMETRIC` para Android < 9 |
| `com.google.android.providers.gsf.permission.READ_GSERVICES` | `recaptcha` (dependencia de Firebase Auth) | Normal | Lo usa la verificación antiabuso de Auth |
| `mx.edu.utez.cazaofertas.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | `androidx.core` | Firma (propio de la app) | Protege receptores internos; ninguna otra app puede obtenerlo |
| `com.google.android.c2dm.permission.RECEIVE` | `firebase_messaging` (2026-12-07, manifiesto fusionado del APK debug) | Normal | Recibir los avisos push de FCM |
| `WAKE_LOCK` | `firebase_messaging` (2026-12-07, manifiesto fusionado del APK debug) | Normal | Procesar un aviso push con la pantalla apagada |

  No aparece ningún permiso de la lista prohibida (ubicación precisa o en
  segundo plano, almacenamiento, contactos, llamadas, SMS,
  `QUERY_ALL_PACKAGES`). Hardware: cámara, ubicación y micrófono se declaran
  `required="false"` (`uses-feature-not-required`); antes Android deducía
  ubicación y micrófono como obligatorios por sus permisos, lo que en una
  tienda ocultaría la app a equipos sin GPS o micrófono, aunque tiene
  alternativa para ambos (zona manual y búsqueda escrita).

## 6. Evidencia pendiente (H6)

Para cerrar H6 faltan las capturas en **dispositivo físico** de los tres estados
de P1, P2, P3, O1 y O2 (la revisión del manifiesto fusionado ya está en la
sección 5). El emulador
sirve para desarrollar, pero no como evidencia (FAQ del enunciado). Guardar las
capturas en `docs/evidencias/permisos/` y completar esta tabla:

| Capacidad | Concedido | Denegado | Denegado permanentemente | Servicio apagado |
| --- | --- | --- | --- | --- |
| P1 Cámara | Pendiente | Pendiente | Pendiente | N/A |
| P2 Ubicación | Pendiente | Pendiente | Pendiente | Pendiente |
| P3 Notificaciones | Pendiente | Pendiente | Pendiente | Pendiente |
| O1 Biometría | Pendiente | Diálogo de confirmación | N/A | N/A |
| O2 Código | Pendiente | Pendiente | Pendiente | N/A |
