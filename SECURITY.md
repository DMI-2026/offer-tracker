# Seguridad de Cazaofertas

Este documento resume los controles que la app aplica hoy y lo que falta
configurar fuera del repositorio (Firebase Console y despliegue). No existe
una app con "cero debilidades"; la meta es defensa en capas y que cualquier
revisión encuentre controles explícitos, no cabos sueltos.

## Identidad y sesiones

- La contraseña la guarda **Firebase Auth** (hash gestionado por Google); la
  app nunca almacena contraseñas.
- Registro con correo duplicado rechazado (`EMAIL_EXISTS`).
- Validación de contraseña en el cliente y en el backend: 10–64 caracteres,
  letras y números. La política de Firebase Console es la que evita saltarse
  la validación del navegador.
- Verificación de correo al registrar; el perfil muestra el estado y permite
  reenviarla.
- Tokens de Firebase verificados en Express con `verifyIdToken(..., true)`
  (incluye revocación). Las alertas se filtran por `req.usuario.uid`.
- El backend puede revocar refresh tokens al cerrar sesión (`/api/auth/cerrar`).
- En móvil el UID vive en Keystore/Keychain; el token lo maneja el SDK nativo.

## Web

- **CSP** por meta etiqueta: solo scripts propios, fuentes locales, conexiones
  a Firebase y API configurada.
- Sin scripts de terceros (GSAP y Google Fonts se sustituyeron por Web
  Animations API y fuentes locales).
- Todo texto que viene del feed se escapa antes de insertarse en el DOM.
- Los enlaces de ofertas solo se abren si son `https`.
- El registro falso/local se eliminó; los guardados y alertas locales se
  declaran como tales.
- Service worker: network-first para código y datos, caché de respaldo para
  abrir sin conexión, y limpieza de versiones viejas.

## API Express

- CORS por lista de orígenes (`CORS_ORIGINS`).
- Rate limit por IP en global, productos, alertas y autenticación.
- Cuerpo JSON máximo 16 KB; timeouts de cabeceras y request.
- Cabeceras `nosniff`, `DENY` de frames, `Referrer-Policy`,
  `Permissions-Policy`, CSP de API y HSTS tras proxy HTTPS.
- Errores internos sin rutas ni detalles; 404 y 400 en JSON.
- Tope de alertas por usuario y global; caché del JSON de ofertas.
- En producción detrás de Render/Heroku: `TRUST_PROXY=1` para que el rate
  limit use la IP real.

## Datos en Firebase

- Firestore: cada documento tiene reglas por `uid`; ofertas solo las escribe
  un editor; reportes, alertas y favoritos solo su dueño; `update` valida
  tipos, no solo el precio.
- Storage: fotos por `uid`, máximo 5 MB y solo JPEG/PNG/WebP (sin SVG).
- Las descargas de Storage usan tokens de Firebase; no se comparten en el
  documento público.

## Pendientes de configuración externa (no son código)

1. **Firebase Console → Password policy:** mínimo 10, mayúscula, minúscula, número y símbolo. Hoy
   Firebase acepta 6 si se llama directo a su API; la web y el backend lo
   bloquean, pero la política del proyecto es la última barrera.
2. **Authentication → Authorized domains:** agregar el dominio de la web.
3. **App Check** y restricciones de API key (dominio web, paquete Android y
   SHA-1) para evitar abuso de cuota/costo.
4. **Plantilla de verificación de correo** revisada y con remitente válido.
5. **Despliegue API:** `FIREBASE_WEB_API_KEY`, `FIREBASE_SERVICE_ACCOUNT_JSON`,
   `TRUST_PROXY=1`, `CORS_ORIGINS` y límites.
6. **Android release:** crear `android/key.properties` y firmar con release;
   hoy el build avisa y cae a debug si falta.

## Pruebas

- Web: 45 pruebas (`node --test`).
- API: 32 pruebas, incluidas cabeceras, CORS, rate limit y puente de auth.
- Móvil: pruebas Flutter y reglas de Firestore en la carpeta `apps/mobile`
  (requieren Flutter/Firebase CLI en la máquina de desarrollo).

## Legal de contenido

- La fuente de descuentos es el RSS público de Promodescuentos. Su `robots.txt`
  permite ese endpoint, pero sus términos prohíben reproducir contenido sin
  autorización.
- La app muestra atribución, enlace a la publicación original y enlaza las
  miniaturas desde el CDN de la fuente (no las aloja). Para producción se
  recomienda autorización o API oficial.
