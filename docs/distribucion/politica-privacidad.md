# Política de privacidad simplificada · Cazaofertas

Última actualización: 2026-12-07. Equipo 5 · UTEZ.

## Qué datos recopilamos

| Dato | Para qué | Retención |
| --- | --- | --- |
| Correo y nombre | Crear y mantener tu cuenta | Mientras exista la cuenta. La app aún no tiene un botón para borrarla; se pide al equipo |
| Foto del producto (opcional) | Adjuntarla a tu reporte de precio. **Se sube a tu cuenta (Firestore), privada: solo tú la ves.** La reducimos antes de subirla | Hasta que borres el reporte: se borra con él |
| Ubicación aproximada | Ubicar la zona de la tienda al registrar un reporte | Hasta que borres el reporte |
| Precio, tienda y producto | Comparar ofertas y mostrar alertas | Hasta que borres el registro |
| Preferencia de notificaciones | Programar el recordatorio diario local | Hasta desactivarla o desinstalar (se queda en el teléfono) |
| Token de notificaciones del teléfono | Enviarte los avisos de precio de tus alertas (Firebase Cloud Messaging, solo Android) | Hasta que cierres sesión, apagues los avisos o el token deje de servir |
| Alertas de precio (búsqueda y precio objetivo) | Revisarlas cada 30 minutos contra las ofertas del día y avisarte | Hasta que borres la alerta |

No recopilamos datos de contacto completos, SMS, llamadas ni historial de
ubicación en segundo plano. La foto del reporte queda ligada a tu cuenta y solo tú puedes verla; no la compartimos con terceros.

## Cómo los protegemos

- El tráfico va por HTTPS en la versión publicada.
- Los tokens de sesión los administra el SDK nativo de Firebase; el identificador
  de sesión se guarda con `flutter_secure_storage`.
- Las reglas de Firestore permiten leer y escribir solo al dueño.
- No hay llaves de servicio ni credenciales dentro de la app ni del repositorio.

## Tus opciones

Puedes desactivar notificaciones en Ajustes, negar permisos y seguir usando la
app con alternativas (zona manual, elegir foto de galería), borrar reportes y
alertas, y cerrar sesión.

## Contacto

Pendiente de definir con el docente antes de publicar en Google Play. Esta
política se muestra de forma simplificada dentro de la app (Ajustes → Privacidad).
