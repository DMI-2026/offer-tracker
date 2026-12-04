# INTEGRACIONES (docs/03-integraciones.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| I-01 | Ningún secreto vive en el repositorio; la configuración de Firebase de la app sí se versiona | Secretos en un archivo versionado | Lo que ya se subió sigue expuesto aunque se borre |
| I-02 | Los precios se piden desde el backend, nunca desde la app | La app llamando directo a cada tienda | La llave de la fuente queda en el servidor y se puede cachear |
| I-03 | Todo dato externo se cachea 6 horas | Sin caché | Evita agotar el límite gratuito y responde aunque la fuente falle |
| I-04 | Firebase `offer-tracker-10c` maneja sesión, perfiles y ofertas compartidas | Guardar sesión y datos sensibles solo en el dispositivo | Auth recuerda la sesión y las reglas de Firestore aplican permisos por identidad |

## Familias y orden en el roadmap

| Orden | Familia | Integración | Para qué | Fase del SOW |
| --- | --- | --- | --- | --- |
| 1 | Autenticación | Firebase Auth | Iniciar sesión sin guardar contraseñas | Fase 3 |
| 2 | Datos de precios | API de agregador de tiendas | Ofertas por producto y por tienda | Fase 1 |
| 3 | Notificaciones | Firebase Cloud Messaging | Aviso de bajada de precio | Fase 2 |
| 4 | Base de datos | PostgreSQL en la nube | Persistir usuarios, precios y alertas | Fase 1 |
| 5 | Sesión y datos del prototipo | Firebase Auth + Firestore | Registrar cuentas, perfiles y demostrar reglas por rol | Fase 3 |

### Firebase Auth y Firestore
- Datos que viajan: correo y nombre del perfil; producto, tienda, precio en centavos, moneda y estado de cada oferta.
- Configuración pública: `firebase_options.dart` y `google-services.json` se versionan; ninguna llave de servicio se guarda en el repositorio.
- Si falla: la app traduce los códigos de Firebase a mensajes entendibles y permite reintentar.
- Permisos: una persona autenticada lee ofertas; solo un UID presente en `editores/{uid}` escribe; nadie elimina documentos.
- Cómo se prueba: pruebas de errores, validaciones, puerta de sesión y mensaje de permiso, más una cuenta normal y una editora en dispositivo.

### Estado de las integraciones (28 nov)
- **Fuente de la demo (D-09):** la web publicada y el cron usan el RSS público de Promodescuentos (`scripts/actualizar-ofertas.mjs`), guardan `apps/web/datos/ofertas.json` y muestran la atribución con enlace a la publicación original. La API puede consumir el mismo feed con `PRECIOS_PROVEEDOR=promodescuentos`; el agregador contratado de I-02/I-03 sigue siendo el plan de producción.
- **F3 proveedor de precios:** implementado en `apps/api/src/servicios/proveedorPreciosServicio.js`, con URL/credencial por entorno, timeout y respaldo. Configurar `PRECIOS_API_URL`, `PRECIOS_API_KEY` y `PRECIOS_TIMEOUT_MS` desde `apps/api/.env.example`.
- **S4 Firebase Admin:** `apps/api/src/servicios/autenticacionServicio.js` verifica `verifyIdToken` usando `FIREBASE_SERVICE_ACCOUNT_JSON` (fuera del repo). Sin token, las rutas de alertas responden 401.
- **FCM (push por bajada de precio):** **pendiente de credenciales y servidor**. La notificación local (P3) ya cubre el mínimo del enunciado. Para activar push hace falta: proyecto FCM con `google-services.json` actualizado, dependencia `firebase_messaging`, permiso `POST_NOTIFICATIONS`, token de dispositivo guardado por usuario y un disparador en la nube que envíe el evento. No se versiona ninguna credencial.

## Detalle por integración

### API de precios
- Datos que viajan: nombre del producto buscado y lista de ofertas (tienda, precio, moneda, fecha).
- Fuente de la demo: RSS de Promodescuentos con el `User-Agent` del proyecto (`Cazaofertas/1.0` + repositorio); la web no aloja imágenes, usa el proxy `images.weserv.nl`. Para producción: autorización por escrito o API/afiliados oficiales (D-09).
- Credenciales: llave en variable de entorno del backend (`.env`, nunca en el repo).
- Si falla: se sirve la última copia en caché (`PRECIOS_CACHE_TTL_MS`, 5 min por defecto) y se marca la fuente como respaldo.
- Límite y costo: plan gratuito con tope mensual de peticiones; se mide el consumo en el panel de la API.
- Cómo se prueba: prueba del backend con una respuesta simulada y una prueba manual documentada en el PR.

### Firebase Auth
- Datos que viajan: correo, nombre y token de sesión.
- Credenciales: `google-services.json` / `firebase_options.dart` versionados (solo identifican el proyecto); la llave de servicio de administrador nunca se sube.
- Si falla: la app deja continuar en modo invitado (solo buscar) sin guardar favoritos ni alertas.

### Firebase Cloud Messaging
- Datos que viajan: token del dispositivo y el texto del aviso.
- Si falla: la alerta queda guardada en la base y se muestra en la lista al abrir la app (R-03).
