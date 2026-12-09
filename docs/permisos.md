# Permisos y privacidad (docs/permisos.md)

> Inventario de capacidades del dispositivo para H6. Última revisión: 2026-12-07.
> Regla general: cada permiso se pide **en contexto**, justo antes de la acción,
> con un diálogo que explica qué se usa, para qué y qué pasa si se niega.
> Si se niega, la app sigue siendo usable con una alternativa.

## 1. Tabla de permisos y capacidades

| Capacidad | Permiso Android (tipo) | Clave iOS | Historia de usuario | Momento de la solicitud | Si se niega | Dato, finalidad y retención | Evidencia (3 estados) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **P1** Cámara | `CAMERA` (ejecución) | `NSCameraUsageDescription` | US-09: fotografiar el producto de un reporte | Al tocar «Tomar foto» en Reportar oferta, tras el diálogo «Usar la cámara» | Se continúa sin foto o se elige de galería | Imagen reducida a 1024 px de ancho / calidad JPEG 60 y de a lo más 300 000 bytes; se sube a Firestore (`fotos/{reporteId}`, D-17), privada: solo la lee, reemplaza o borra su dueño, y se conserva mientras exista el reporte (se borra con él); además queda una copia en el directorio privado de la app para verla sin red | Capturas pendientes en dispositivo físico |
| **P1** Galería | Sin permiso de almacenamiento (selector del sistema) | `NSPhotoLibraryUsageDescription` | US-09: elegir una foto ya guardada | Al tocar «Elegir de galería» | Se continúa sin foto | Misma finalidad, destino (Firestore, privada) y retención que la cámara: se sube a Firestore, privada, mientras exista el reporte | Capturas pendientes |
<<<<<<< HEAD
| **P2** Ubicación en primer foreground | `ACCESS_COARSE_LOCATION` (ejecución) | `NSLocationWhenInUseUsageDescription` | US-10: ubicar la tienda del reporte (único uso: la cercanía de tiendas se quitó, D-16) | Al tocar «Usar mi ubicación», tras el diálogo «Usar tu ubicación» si el permiso aún no está concedido; la zona pasa a «Cercana a mi ubicación» | Se elige una zona manual (Centro, Norte, Sur, Oriente, Poniente); elegirla descarta la ubicación | Coordenadas redondeadas a 3 decimales (~110 m, `ReportesController`), nunca con precisión de metros; las reglas exigen que estén en rango (C-18); se eliminan con el reporte | Capturas pendientes en dispositivo físico |
| **P3** Notificaciones (locales y push) | `POST_NOTIFICATIONS` (ejecución, Android 13+) y `RECEIVE_BOOT_COMPLETED` (instalación, para reprogramar el recordatorio tras reiniciar) | Autorización en ejecución (sin push: la app no tiene configuración de Firebase para iOS ni APNs; D-15) | US-11: aviso push en Android cuando una oferta del día llega al precio objetivo de una alerta (revisado cada 30 min por la API) y recordatorio diario local a las 9:00 | Al crear una alerta (una vez por sesión, «Avisos de precio») o al activar «Avisos de precio» o «Recordatorio de precios» en Ajustes (en el diseño de la web, el interruptor «Recordatorio diario» de Cuenta → Ajustes y privacidad, y «Avisos push de alertas» en Cuenta), siempre tras el diálogo explicativo; nunca al arrancar | Sin avisos ni recordatorio; las alertas siguen guardadas y se revisan en la app; se puede reintentar desde Alertas o Ajustes | Recordatorio: preferencia local, no se sube. Avisos: el token de FCM del teléfono se guarda en `dispositivos/{uid}` (solo el dueño y la API lo leen) y se borra al cerrar sesión, al apagar los avisos o si FCM lo invalida | Pendiente en dispositivo físico |
=======
| **P2** Ubicación en primer foreground | `ACCESS_COARSE_LOCATION` (ejecución) | `NSLocationWhenInUseUsageDescription` | US-10: ubicar la tienda del reporte (único uso: la cercanía de tiendas se quitó, D-16) | Al tocar «Usar mi ubicación», tras el diálogo «Usar tu ubicación» si el permiso aún no está concedido; la zona pasa a «Cercana a mi ubicación» | Se elige una zona manual de la lista (Centro, Norte, Sur, Oriente, Poniente y, en el diseño de la web, también Plaza comercial, Periferia y En línea); elegirla descarta la ubicación | Coordenadas redondeadas a 3 decimales (~110 m, `ReportesController`), nunca con precisión de metros; las reglas exigen que estén en rango (C-18); se eliminan con el reporte | Capturas pendientes en dispositivo físico |
| **P3** Notificaciones (locales y push) | `POST_NOTIFICATIONS` (ejecución, Android 13+) y `RECEIVE_BOOT_COMPLETED` (instalación, para reprogramar el recordatorio tras reiniciar) | Autorización en ejecución (sin push: la app no tiene configuración de Firebase para iOS ni APNs; D-15) | US-11: aviso push en Android cuando una oferta del día llega al precio objetivo de una alerta (revisado cada 30 min por la API) y recordatorio diario local a las 9:00 | Al crear una alerta (una vez por sesión, «Avisos de precio») o al activar «Avisos de precio» o «Recordatorio de precios» en Ajustes, siempre tras el diálogo explicativo; nunca al arrancar | Sin avisos ni recordatorio; las alertas siguen guardadas y se revisan en la app; se puede reintentar desde Alertas o Ajustes | Recordatorio: preferencia local, no se sube. Avisos: el token de FCM del teléfono se guarda en `dispositivos/{uid}` (solo el dueño y la API lo leen) y se borra al cerrar sesión, al apagar los avisos o si FCM lo invalida | Pendiente en dispositivo físico |
>>>>>>> origin/feat/123a-reportes-nube
| **O1** Biometría | `USE_BIOMETRIC` (instalación) | `NSFaceIDUsageDescription` | Confirmar guardar, editar o borrar un reporte | Al confirmar la acción, si el dispositivo la soporta **y** tiene una huella o rostro registrado (`getAvailableBiometrics`); `MainActivity` es `FlutterFragmentActivity`, que exige `local_auth` | Respaldo: al guardar, diálogo «¿Guardar este reporte?» con el resumen; editar y borrar ya tienen su diálogo; no hay PIN | No se guarda ningún dato biométrico | Capturas pendientes |
| **O2** Escáner QR/código | `CAMERA` (ejecución) | `NSCameraUsageDescription` | US-12: anotar el código del producto en un reporte | Al tocar «Escanear código» en el formulario, tras el diálogo «Usar la cámara para escanear» si el permiso no está concedido; si la cámara falla, mensaje en español con «Abrir ajustes» | Se escriben los datos a mano | El código se anota en la descripción del reporte («Código: …»), no en «Producto» | Capturas pendientes |
| **Voz** Búsqueda por voz | `RECORD_AUDIO` (ejecución) y la consulta `android.speech.RecognitionService` en `<queries>` (Android 11+) | `NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription` | Buscar un producto dictando (`es-MX`) | Al tocar el micrófono (en el diseño de la web, con una explicación previa una vez por sesión); mientras escucha dice «Escuchando…» | Se escribe el producto; sin servicio de voz: «La búsqueda por voz no está disponible en este teléfono» | El audio lo procesa el servicio de voz; no se almacena en la app | Pendiente |
| **O7** Contacto / WhatsApp | Sin permisos (`url_launcher` con `wa.me`) | Sin clave | US-13: enviar una oferta a un contacto | Al elegir «Enviar por WhatsApp» en un reporte o en la ficha de una oferta (diseño de la web) y escribir el número (a 10 dígitos se le antepone la lada 52; si no es válido, se avisa y no se abre nada) | Se usa «Compartir» del sistema | Teléfono escrito por el usuario; no se almacena | Capturas pendientes |
| **O10** Compartir | Sin permisos | Sin clave | US-13: compartir la comparación | Al elegir «Compartir» en un reporte o en la ficha de una oferta (hoja del sistema, texto: nombre, precio y enlace) | No aplica | Texto generado por la app; no se guarda | Capturas pendientes |

**Misma conducta en el diseño de la web (`CazaApp`, `lib/web/`).** «Reportar
precio» (`lib/web/reporte.dart`) y «Mis reportes» (`lib/web/mis_reportes.dart`,
se abre desde Cuenta → Ajustes y privacidad) usan los mismos servicios que la
pantalla nativa: P1 pide la cámara con el texto de §2 (si ya está concedida no
se repite la explicación), reduce la foto a 1024 px / calidad 60, la valida
(JPEG real, a lo más 300 000 bytes, «La foto pesa demasiado; acércate más o
elige otra») y la sube a `fotos/{reporteId}` **después** de crear el reporte,
que lleva `con_foto: true`; si la foto falla, el reporte se conserva y se avisa
«Guardamos el reporte, pero la foto no se pudo subir». P2 ya no se pide al abrir
el formulario sino al tocar «Usar mi ubicación», con los tres estados, el aviso
de servicio apagado y la lista de zonas (Centro, Norte, Sur, Oriente,
Poniente, Plaza comercial, Periferia, En línea) como alternativa. O1 confirma
con biometría antes de publicar, editar o borrar un reporte (respaldo: diálogo
de confirmación). Al borrar un reporte con foto se borra primero `fotos/{id}` y
luego el reporte.

`ACCESS_FINE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, permisos de almacenamiento,
`READ_CONTACTS`, `CALL_PHONE`, `READ_SMS` y `QUERY_ALL_PACKAGES` **no se usan**.
O2 reutiliza la cámara de P1 y no suma un permiso nuevo. Desde D-17 la foto
de P1 se sube a Firestore (`fotos/{reporteId}`), privada y solo para su dueño: no hay Firebase Storage ni subida a ningún servidor propio. Las optativas elegidas
suman **O1 (2) + O2 (2) + O7 (1) + O10 (1) = 6 puntos**, con cuatro capacidades
distintas y ninguna de 3 puntos (no requiere aprobación extraordinaria).

## 2. Textos de propósito (en español, en la pantalla previa)

- Cámara: «Usamos la cámara sólo para tomar la foto del producto que estás
  reportando. La reducimos y se sube a tu cuenta: solo tú la ves. Si la niegas, puedes
  elegir una foto de la galería.» En iOS,
  `NSCameraUsageDescription` cubre la foto del reporte y el lector de códigos,
  y `NSPhotoLibraryUsageDescription` aclara que la foto se sube a tu cuenta y solo tú la ves.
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
| Foto del producto | Documentar el reporte de precio | Mientras exista el reporte (se borra con él) | **Sí** (D-17): `fotos/{reporteId}` en Firestore, JPEG reducido en base64, privada (solo su dueño la lee). El documento `reportes/{id}` lleva `con_foto` y no `foto_url`. Copia local en el directorio privado de la app (`fotos_reportes/{uid}/{id}.jpg`, ruta armada solo con ids validados) como caché. «Ver foto» aparece si el reporte tiene `con_foto` y nunca muestra fotos de otra cuenta. |
| Coordenada redondeada a 3 decimales / zona | Ubicar la tienda del reporte | Hasta que se borre el reporte | Sí, dentro del documento `reportes/{id}` |
| Precio, tienda, producto y descripción | Comparar ofertas | Hasta que se borre el reporte | Sí, `reportes/{id}` |
| Preferencia de recordatorio | Programar la notificación local | Hasta desinstalar o desactivar | No |
| Token de notificaciones (FCM) y plataforma | Enviar al teléfono los avisos de precio de las alertas | Hasta cerrar sesión, apagar los avisos o que FCM lo invalide | Sí, `dispositivos/{uid}` (solo el dueño y la API) |
| Preferencia «avisos apagados» | No volver a registrar el token si la persona apagó los avisos | Hasta desinstalar o volver a activarlos | No |
| Código de barras leído | Anotarlo en la descripción del reporte | Hasta que se borre el reporte | Sí, como texto de la descripción en `reportes/{id}` |

El aviso de privacidad simplificado está en Ajustes; la política pública se
documenta en `docs/distribucion/README.md`.

## 5. Manifiesto fusionado (evidencia)

Revisado el **APK de release**, no el manifiesto del proyecto (#41). Artefacto
inspeccionado: `cazaofertas-2.1.0-arm64.apk` (release arm64, versión 2.1.0 código 3, 2026-12-09, `aapt dump badging`),
extrayendo el `AndroidManifest.xml` compilado:

```bash
unzip -p app-release.apk AndroidManifest.xml | strings -el | grep permission
```

Permisos que **declara la app** (los que usan las capacidades):

| Permiso | Origen | Capacidad |
| --- | --- | --- |
| `CAMERA` | app / `image_picker`, `mobile_scanner` | P1 y O2 |
| `ACCESS_COARSE_LOCATION` | app / `geolocator` | P2 |
| `POST_NOTIFICATIONS` | app / `flutter_local_notifications` | P3 |
| `USE_BIOMETRIC` (+ `USE_FINGERPRINT`) | app / `local_auth` | O1 |
| `RECORD_AUDIO` | app / `speech_to_text` | búsqueda por voz |
| `RECEIVE_BOOT_COMPLETED` | `flutter_local_notifications` | recordatorios |
| `INTERNET`, `ACCESS_NETWORK_STATE` | app / Firebase | red |

Permisos que agregan los plugins de Firebase (`c2dm.permission.SEND/RECEIVE`,
`READ_GSERVICES`, `BIND_JOB_SERVICE`, `WAKE_WINDOW`, `VIBRATE`, `DUMP`) y que
**no** son datos del usuario.

**Permisos prohibidos (4.4): ninguno presente.** No hay
`READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `MANAGE_EXTERNAL_STORAGE`,
`READ_MEDIA_IMAGES/VIDEO`, `READ_CONTACTS`, `READ_SMS`, `SEND_SMS`,
`READ_CALL_LOG`, `CALL_PHONE`, `SYSTEM_ALERT_WINDOW`, `QUERY_ALL_PACKAGES`,
`ACCESS_BACKGROUND_LOCATION` ni `ACCESS_FINE_LOCATION`.

## 6. iOS (`Info.plist`)

| Clave | Texto en la app |
| --- | --- |
| `NSCameraUsageDescription` | Usamos la cámara para tomar la foto del producto que reportas y para leer su código de barras. La foto se sube a tu cuenta y solo tú la ves. |
| `NSPhotoLibraryUsageDescription` | Elegimos una foto de tu galería solo para el reporte de precio; se sube a tu cuenta y solo tú la ves. |
| `NSLocationWhenInUseUsageDescription` | Usamos tu ubicación aproximada solo al registrar un reporte para saber la zona de la tienda; no guardamos precisión de metros. |
| `NSFaceIDUsageDescription` | Usamos Face ID solo para confirmar que tú autorizas publicar o borrar un reporte. |
| `NSMicrophoneUsageDescription` | Usamos el micrófono solo cuando eliges buscar por voz un producto. |
| `NSSpeechRecognitionUsageDescription` | Usamos el reconocimiento de voz solo para convertir lo que dices en el término de búsqueda. |

Las seis claves existen en `apps/mobile/ios/Runner/Info.plist` (#40).

## 7. Lo que falta para cerrar la evidencia

- Probar los **tres estados** de P1, P2 y P3 en un **dispositivo físico** (el
  emulador no cuenta) y pegar las capturas en la tabla de §3.
- Correr la misma revisión del manifiesto sobre el APK firmado con el keystore
  del equipo (el de arriba es el build de release de CI).
