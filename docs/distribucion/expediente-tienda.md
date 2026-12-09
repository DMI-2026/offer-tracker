# Expediente de distribución pública (H7)

> Estado: **listo para enviar**; requiere cuenta de publicador para subirlo.
> Proyecto: `offer-tracker-10c` · Versión `3.2.2+11` · Paquete `mx.edu.utez.cazaofertas`.

## 1. Ficha

| Campo | Valor |
| --- | --- |
| Nombre de la app | Cazaofertas |
| Categoría | Compras |
| Descripción corta (máx. 80) | Ofertas del día de varias tiendas y un aviso cuando llegan a tu precio. |
| Desarrollador | Equipo 5 · Desarrollo Móvil Integral · UTEZ |
| Correo de contacto | **Pendiente de definir con el docente** (no se inventa uno). |
| Sitio web / política de privacidad | `docs/distribucion/politica-privacidad.md` (URL pública pendiente de hosting) |
| Clasificación de contenido | Todos · Sin violencia, desnudos, drogas ni apuestas |
| Público objetivo | Mayores de 13 años |
| Idioma | Español (México) |

## 2. Descripción completa

Cazaofertas te ayuda a decidir mejor antes de comprar. Busca un producto entre
las ofertas del día de varias tiendas, ordénalas por precio y guarda alertas:
la app te manda un aviso cuando una oferta llega a tu precio objetivo.

- Busca por producto, marca o categoría y ordena por menor precio.
- Reporta una oferta real con foto (se sube a tu cuenta y solo tú la ves) y ubicación de la tienda.
- Guarda favoritos y alertas en tu cuenta con acceso restringido.
- Confirma acciones sensibles con biometría o escanea códigos de barras.
- Funciona sin conexión: conserva el último resultado y permite reintentar.
- Avisos de precio (push) con tu permiso, un recordatorio diario opcional,
  modo oscuro y onboarding.

## 3. Capturas

Las capturas están en `docs/evidencias/tienda/`:

| Archivo | Pantalla |
| --- | --- |
| `01-onboarding.png` | Primer arranque / onboarding |
| `02-acceso.png` | Inicio de sesión y recuperación |
| `03-busqueda-api.png` | Búsqueda conectada a la API (3 ofertas) |
| `04-web-api.jpg` | Versión web consumiendo la misma API |

> Para Google Play se recomienda regenerar las capturas en los tamaños oficiales
> (teléfono 1080×1920 y tablet 2048×1536). Las adjuntas son capturas reales del
> dispositivo/emulador y sirven como evidencia del hito.

## 4. Formulario de Seguridad de los datos

| Pregunta de Google Play | Respuesta |
| --- | --- |
| ¿Recopila datos? | Sí |
| Datos recopilados | Correo electrónico, nombre, ubicación aproximada (del reporte), alertas de precio y el token de notificaciones del dispositivo (ID de dispositivo, `dispositivos/{uid}`). La preferencia del recordatorio se queda en el teléfono. La foto opcional del reporte sí se recopila (D-17): se sube a Firestore, ligada a la cuenta y privada (solo su dueño la lee) |
| Finalidad | Autenticar, asociar reportes y alertas al dueño, ubicar la zona de la tienda de un reporte y enviar los avisos de precio por FCM |
| ¿Se comparten con terceros? | No se venden ni comparten para publicidad |
| Procesamiento en la nube | Sí: Firebase Auth, Firestore y Cloud Messaging (`offer-tracker-10c`) y la API propia en Oracle Cloud (`cazaofertas.duckdns.org`, D-11), que busca ofertas y envía los avisos |
| Cifrado en tránsito | HTTPS en release; tráfico local solo en debug con `adb reverse` |
| Cifrado en reposo | Tokens administrados por SDK nativo; uid en `flutter_secure_storage`; reglas por identidad |
| Eliminación del usuario | La persona borra desde la app sus reportes, alertas y favoritos; la foto (en la nube y la copia local) se borra con su reporte; el token se borra al cerrar sesión o apagar los avisos. La app aún no tiene un botón para borrar la cuenta: el perfil `usuarios/{uid}` y la cuenta de Firebase Auth los borra el equipo a petición (M-04). Google Play exige ofrecer el borrado de la cuenta antes de publicar |
| Política de privacidad | `docs/distribucion/politica-privacidad.md` |
| Contacto para privacidad | Pendiente de definir |

## 5. Procedimiento de publicación

1. Generar AAB firmado (ya documentado en `README.md` de distribución).
2. Crear la ficha en Google Play Console con los datos anteriores.
3. Subir el AAB a la pista de **pruebas internas**.
4. Completar el formulario de Seguridad de los datos con esta tabla.
5. Publicar la política de privacidad en una URL pública y pegarla en la ficha.
6. Promocionar a producción después de la defensa.

## 6. Pendiente externo

- Cuenta de publicador y aceptación de políticas de Google Play.
- URL pública de la política de privacidad.
- Correo de contacto oficial del equipo.
- Opción para borrar la cuenta desde la app (o un enlace para pedirlo), que
  Google Play exige a las apps que crean cuentas; hoy no existe.
