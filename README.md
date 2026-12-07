# offer-tracker · cazaofertas

Aplicación que busca un producto entre las ofertas del día de varias tiendas (RSS de Promodescuentos), las ordena por precio y, en la app Android, manda un aviso push cuando una oferta llega al precio objetivo de una alerta (D-15; iOS no está configurado).

Sitio publicado: https://dmi-2026.github.io/offer-tracker/

La web publicada muestra las mejores ofertas del día en México (del RSS de
Promodescuentos; cada oferta es de una sola tienda y abre su publicación
original). Sus guardados y alertas se quedan en el navegador y las alertas se
revisan solo mientras la página está abierta; los avisos al celular son de la
app Android.

Proyecto integrador del equipo 5 de 10.º C, Desarrollo Móvil Integral.

## Roles del equipo

| Rol | Persona | Archivos |
| --- | --- | --- |
| Líder y coordinación del repositorio | Victor Javier Brito Vega | Base, documentación de proceso, accesibilidad y publicación |
| Interfaz y experiencia móvil | PanAdir | Sistema visual, componentes, responsive y microinteracciones |
| Lógica, datos y pruebas | Sergio Jhoel Garduño Cruz | Modelo de datos, filtros, cálculos y pruebas |
| Documentación y contenido | Gael Castañeda Beltrán | SOW, PRD, convenciones y textos |
| Catálogo y control de calidad | Josué Rosales García | Catálogo de productos, imágenes y pruebas de datos |
| Integraciones, rendimiento y revisión | José Eduardo Casarrubias Aleman | PWA, accesibilidad, rendimiento y revisión de PR |

Los roles rotan en la semana 9. Cada persona trabaja en sus propias ramas y otra
persona aprueba su PR.

## Cómo correr

Requisitos: Flutter 3.47.0 (fijado en `apps/mobile/.fvmrc`), Node.js 22 o posterior (lo exige `firebase-admin` 14) y Git Bash en Windows.

App web (ofertas del día):

    cd apps/web
    python -m http.server 8095

Abre `http://localhost:8095`. La portada lee `apps/web/datos/ofertas.json`
(no la API, D-14; contrato en `apps/web/docs/api.md`) y sus pruebas viven en
`apps/web/tests/`:

    cd apps/web
    node --test

Backend (Node + Express):

    cd apps/api
    npm ci
    npm start

La API queda disponible en `http://localhost:3000`.

App móvil (Flutter):

    cd apps/mobile
    flutter pub get
    flutter analyze
    flutter test
    flutter run   # depuración: API en localhost:3000; release: https://cazaofertas.duckdns.org
    flutter run --dart-define=API_BASE_URL=https://OTRO-SERVIDOR   # opcional

La app usa el proyecto Firebase `offer-tracker-10c`. Email/Password debe estar
habilitado en Authentication y las reglas se publican desde `apps/mobile` con
`firebase deploy --only firestore:rules`; los pasos de consola pendientes (reglas,
dominio, correos y política de contraseñas) están en `docs/tareas-consola.md`. La configuración pública de Android
se versiona; nunca agregues llaves de servicio ni contraseñas. Las capturas y
el reporte de pruebas están en `docs/evidencias/firebase/` y `docs/pruebas.md`.

Sustituye la URL por el origen HTTPS de Express accesible desde el teléfono.
Para probar en Android por USB con el servidor local, inicia Express con
`npm ci` y `npm start` desde `apps/api`. Desde `apps/mobile`, ejecuta
`adb reverse tcp:3000 tcp:3000` y después `flutter run`. En debug la app usa
`localhost:3000`. Sin `.env`, la API de desarrollo responde con el catálogo de
ejemplo (`fuente: "catalogo-simulado"`, con aviso): busca «audífonos» para ver
sus tres ofertas. Con `cp .env.example .env` (`PRECIOS_PROVEEDOR=promodescuentos`)
busca en las ofertas reales de `apps/web/datos/ofertas.json`. Para probar el reintento, detén Express, busca otra vez y vuelve
a iniciarlo antes de tocar «Reintentar».

Avisos de precio (FCM): con sesión y el permiso de notificaciones (se pide
con explicación al crear una alerta o en Ajustes → «Avisos de precio»), la
app guarda el token del teléfono en `dispositivos/{uid}` y la API, cada 30
minutos, avisa cuando una oferta del día cuyo título contiene tu búsqueda
llega a tu precio objetivo (D-15). El «Recordatorio de precios» de Ajustes es
otra cosa: un recordatorio local diario a las 9:00. En las pruebas FCM es un
doble (`test/notificaciones/fakes_avisos.dart`).

Para conocer los endpoints disponibles, consulta `apps/api/README.md`.

## Comandos de verificación

Al clonar, activa el hook del repositorio una sola vez:

    git config core.hooksPath .githooks

Después ejecuta desde macOS, Linux o Git Bash en Windows:

    ./scripts/check.sh
    cd apps/api && node --test
    cd apps/web && node --test
    node --test scripts/actualizar-ofertas.test.mjs

El hook pre-commit ejecuta `./scripts/check.sh` antes de cada commit. El workflow `.github/workflows/ci.yml` ejecuta lo mismo en cada PR hacia `dev` y `main`; las ramas deben exigir ese check en la protección de rama.

## Seguridad

Ver [SECURITY.md](SECURITY.md) para los controles y lo que se configura en Firebase Console.
