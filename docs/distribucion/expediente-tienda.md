# Expediente de distribución pública (H7)

> Estado: **listo para enviar**; requiere cuenta de publicador para subirlo.
> Proyecto: `offer-tracker-10c` · Versión `1.0.0+1` · Paquete `mx.edu.utez.cazaofertas`.

## 1. Ficha

| Campo | Valor |
| --- | --- |
| Nombre de la app | Cazaofertas |
| Categoría | Compras |
| Descripción corta (máx. 80) | Compara precios entre tiendas y avisa cuando bajan. |
| Desarrollador | Equipo 5 · Desarrollo Móvil Integral · UTEZ |
| Correo de contacto | **Pendiente de definir con el docente** (no se inventa uno). |
| Sitio web / política de privacidad | `docs/distribucion/politica-privacidad.md` (URL pública pendiente de hosting) |
| Clasificación de contenido | Todos · Sin violencia, desnudos, drogas ni apuestas |
| Público objetivo | Mayores de 13 años |
| Idioma | Español (México) |

## 2. Descripción completa

Cazaofertas te ayuda a decidir mejor antes de comprar. Busca un producto, compara
precios de varias tiendas y guarda alertas para recibir un aviso cuando baje.

- Busca por producto, marca o categoría y ordena por menor precio.
- Reporta una oferta real con foto (se queda en tu teléfono) y ubicación de la tienda.
- Guarda favoritos y alertas en tu cuenta con acceso restringido.
- Confirma acciones sensibles con biometría o escanea códigos de barras.
- Funciona sin conexión: conserva el último resultado y permite reintentar.
- Incluye notificaciones locales, modo oscuro y onboarding.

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
| Datos recopilados | Correo electrónico, nombre, ubicación aproximada, preferencias de notificación. La foto del reporte no se recopila: se guarda solo en el teléfono (D-13) |
| Finalidad | Autenticar, asociar reportes al dueño, ubicar la zona de la tienda de un reporte y enviar recordatorios |
| ¿Se comparten con terceros? | No se venden ni comparten para publicidad |
| Procesamiento en la nube | Sí: Firebase Auth y Firestore (`offer-tracker-10c`) |
| Cifrado en tránsito | HTTPS en release; tráfico local solo en debug con `adb reverse` |
| Cifrado en reposo | Tokens administrados por SDK nativo; uid en `flutter_secure_storage`; reglas por identidad |
| Eliminación del usuario | Los documentos `reportes`, `alertas` y `usuarios/{uid}` se eliminan con el dueño; la foto local se borra con su reporte o al desinstalar |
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
