# Permisos y privacidad (docs/permisos.md)

Inventario de capacidades del dispositivo y permisos. Se completa durante la
Unidad III (H6). Última revisión: 2026-11-12.

## Regla general

Cada permiso se pide **en contexto**, justo antes de la acción que lo necesita,
con un diálogo que explica qué se usa, para qué y qué pasa si se niega. La app
debe seguir siendo usable si el permiso se rechaza (degradación funcional).

## Tabla de permisos

| Capacidad | Permiso Android (tipo) | Clave iOS | Historia | Momento de la solicitud | Si se niega | Dato, finalidad y retención | Evidencia (3 estados) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P3 Notificaciones locales | `POST_NOTIFICATIONS` (ejecución, Android 13+) | Autorización en ejecución; no requiere clave en `Info.plist` | US-11: recibir un aviso cuando baje el precio | Al activar «Recordatorio de precios» en Ajustes, después del diálogo «Activar notificaciones» | La app sigue buscando precios; el interruptor queda apagado y se puede reintentar. Si está bloqueado, se ofrece «Abrir ajustes» | Preferencia local del recordatorio. No se sube al servidor ni se comparte; se borra al desinstalar | Pendiente en dispositivo físico |
| P1 Cámara o galería | `CAMERA` (ejecución, solo si se usa cámara) | `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` | US-09: adjuntar una foto a un registro | Al tocar «Tomar foto» o «Elegir de galería» | Se puede continuar sin foto o elegir la galería si se negó la cámara | Imagen reducida antes de subir; se asocia al registro del usuario; se elimina con el registro | Pendiente |
| P2 Ubicación en primer plano | `ACCESS_COARSE_LOCATION` (ejecución) | `NSLocationWhenInUseUsageDescription` | US-10: ver tiendas cercanas | Al tocar «Usar mi ubicación» | Se elige una zona o dirección manual de una lista | Coordenadas aproximadas para ordenar tiendas; no se guardan en el servidor | Pendiente |

`ACCESS_FINE_LOCATION` no se usa: la comparación de tiendas no necesita
precisión de metros. `ACCESS_BACKGROUND_LOCATION` queda fuera de alcance.

## Permisos prohibidos

No se declaran `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`,
`MANAGE_EXTERNAL_STORAGE`, `READ_MEDIA_IMAGES`, `READ_CONTACTS`, `READ_SMS`,
`SEND_SMS`, `READ_CALL_LOG`, `CALL_PHONE`, `SYSTEM_ALERT_WINDOW` ni
`QUERY_ALL_PACKAGES`. Para archivos y fotos se usan los selectores del sistema.

## Notificaciones (P3)

- Paquete: `flutter_local_notifications` 22.3.3 y `permission_handler` 12.0.1.
- Zona horaria: `flutter_timezone` 5.1.1 para programar a las 9:00 locales.
- Canal de Android: `recordatorios_precio` («Recordatorios de precio»).
- Al activar el interruptor se programa un recordatorio diario a las 9:00 en
  la zona horaria del dispositivo; al desactivarlo se cancelan el diario y el
  de prueba.
- La notificación de prueba se programa a los 5 segundos con
  `AndroidScheduleMode.inexactAllowWhileIdle`; no requiere permiso de alarmas
  exactas.
- El permiso se solicita solo al activar el interruptor de Ajustes, nunca al
  abrir la app.
- La versión release no muestra mensajes técnicos; el aviso de privacidad está
  dentro de la app, en Ajustes.

## Evidencia pendiente

Para H6 falta probar en un dispositivo físico los tres estados de P3:
concedido, denegado y denegado permanentemente, con capturas de cada uno.
También falta la prueba en dispositivo de P1 y P2.
