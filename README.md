# offer-tracker · cazaofertas

Aplicación que busca un producto entre las ofertas del día de varias tiendas (RSS de Promodescuentos), las ordena por precio y, en la app Android, manda un aviso push cuando una oferta llega al precio objetivo de una alerta (D-15; iOS no está configurado).

Sitio publicado: https://dmi-2026.github.io/offer-tracker/

La web publicada muestra las mejores ofertas del día en México (del RSS de
Promodescuentos; cada oferta es de una sola tienda y abre su publicación
original). Sus guardados y alertas se quedan en el navegador y las alertas se
revisan solo mientras la página está abierta; los avisos al celular son de la
app Android.

Proyecto integrador del equipo 5 de 10.º C, Desarrollo Móvil Integral.

## Caso

Cazaofertas ayuda a quien compra en línea a encontrar el mejor precio de un
producto entre las ofertas del día de varias tiendas, a guardar favoritos, a crear
alertas con un precio objetivo y a reportar el precio que vio en una tienda con
foto, ubicación aproximada y código de barras (la foto del reporte se sube a
Firestore, solo su dueño). Las ofertas salen del RSS de
Promodescuentos (D-14); la API Express corre en Docker en un servidor de Oracle
(D-11) y los datos de cuenta, reportes, alertas y favoritos viven en Firebase
(proyecto `offer-tracker-10c`). El enunciado del curso es
`proyecto-integrador_enunciado.pdf`; el alcance está en `docs/01-alcance.md`.

Estado de lo que ya cumple y de lo que falta: `docs/estado.md`. Permisos y
privacidad: `docs/permisos.md`. Pruebas: `docs/pruebas.md`. Distribución:
`docs/distribucion/`. Bitácora de uso de IA (Nivel 4): `docs/ia/bitacora.md`.

## Integrantes

| Integrante | Usuario de Git / GitHub |
| --- | --- |
| Victor Javier Brito Vega | `VictorBrito13` (en commits aparece también como «Victor Javier Brito Vega») |
| Diego Adir Mesino Escobar | `PanAdir` (en GitHub `adircracknew26`) |
| Sergio Jhoel Garduño Cruz (KUKI) | `kuisser116` |
| Gael Castañeda Beltrán | `GaelCast9` |
| Josué Manuel Rosales García | `Josue-rg` (en commits aparece también como «Josue Manuel Rosales Garcia») |
| José Eduardo Casarrubias Aleman | `LaloAleman18` (en commits aparece también como «José Eduardo Casarrubias Aleman») |

Cada persona trabaja en sus propias ramas y otra persona aprueba su PR; la
coordinación fusiona a `dev` (C-03).

## Responsables por capacidad

Cada capacidad (la numeración es la del enunciado: F = requisito funcional,
S = seguridad, P = base del dispositivo, O = optativa) tiene un responsable que
debe poder explicarla y modificarla en vivo. Las rutas son verificables con
`git log -- <ruta>`. «Apoyo» son otros integrantes con commits en esa ruta.

| Capacidad | Responsable | Dónde está | Evidencia (commits / PR) |
| --- | --- | --- | --- |
| **F1** Autenticación en la app (registro, inicio, cierre, restauración, recuperar contraseña) | José Eduardo Casarrubias (`LaloAleman18`) | `apps/mobile/lib/sesion/` | PR #26 (`dea4d53`), `7ee8a05` (recuperación). Apoyo: Gael, endurecimiento en PR #64, #89 y #93 |
| **F1** Autenticación en la web y puente `/api/auth` | Sergio Garduño (`kuisser116`) | `apps/web/js/auth.js`, `apps/api/src/seguridad.js`, `apps/api/src/rutas/authRutas.js` | PR #55 (`9f1e10e`, `17f8f3b`) |
| **F2** Entidad `reportes` con dueño (alta, consulta, edición, baja) | José Eduardo Casarrubias | `apps/mobile/lib/reportes/`, `apps/mobile/lib/nube/` | `7ee8a05`, PR #26. Apoyo: Gael (PR #62, #105) |
| **F2** Favoritos en la nube y **F6** cuatro estados (carga, datos, vacío, error) | Diego Adir Mesino (`PanAdir`) | `apps/mobile/lib/favoritos/`, `apps/mobile/test/favoritos/` | PR #28 (`a2da90f`) |
| **F2** Alertas en la API (repositorio sobre Firestore) | Diego Adir Mesino (`PanAdir`) | `apps/api/src/db/alertasRepositorio.js` | `d34049b`, integrado en PR #79 |
| **F3** API de terceros: feed de Promodescuentos hacia `ofertas.json` | Sergio Garduño (`kuisser116`) | `scripts/actualizar-ofertas.mjs`, `.github/workflows/ofertas.yml` | PR #34 (`8e923cc`), #38, #55 |
| **F3** Proveedor de precios con timeout, validación y respaldo | José Eduardo Casarrubias | `apps/api/src/servicios/proveedorPreciosServicio.js` | `427a00d`, PR #36 |
| **F3 / S7** Calidad de los datos: pruebas del feed y del catálogo, fuentes y licencias | Josué Rosales (`Josue-rg`) | `scripts/actualizar-ofertas.test.mjs`, `apps/web/tests/datos.test.js`, `apps/web/tests/busqueda.test.js`, `apps/web/js/datos.js`, `docs/fuentes.md` | PR #12 a #20 (ramas `datos/*`), #57 |
| **F4** Navegación y pantallas de la app | José Eduardo Casarrubias | `apps/mobile/lib/navegacion/`, `apps/mobile/lib/inicio/`, `apps/mobile/lib/ajustes/`, `apps/mobile/lib/diseno/` | PR #3, #6, #8 (`b8552fb`) |
| **F5 / S7** Formularios y entradas validadas (cliente, API y web) | Victor Brito (`VictorBrito13`) | `apps/mobile/lib/core/validacion.dart`, `apps/web/js/dominio/validacion.js`, `apps/api/src/` | PR #56 (`a831111`, `fc13ec2`, `1d8718a`). Reglas equivalentes en Firestore: Gael, PR #81 (C-18) |
| **F7** Sin conexión (detección, aviso, reintento) | José Eduardo Casarrubias | `apps/mobile/lib/busqueda/servicio_conectividad.dart` | `427a00d` |
| **S1** Sesión en almacenamiento seguro | José Eduardo Casarrubias | `apps/mobile/lib/capacidades/servicio_sesion_segura.dart` | `7ee8a05` |
| **S2 / S3** HTTPS, cero secretos y verificación en CI | Sergio Garduño (`kuisser116`) | `.github/workflows/ci.yml`, `SECURITY.md` | `17f8f3b`, `9b3947a`, PR #55 |
| **S4** Reglas de Firestore probadas (dueño, tamaños, correo verificado) | Gael Castañeda (`GaelCast9`) | `apps/mobile/firestore.rules`, `apps/mobile/rules-tests/` | PR #62, #81, #94, #105. Origen en PR #26 y #30 (José Eduardo) |
| **S5** Registro sin datos personales ni tokens | Gael Castañeda (`GaelCast9`) | `apps/mobile/lib/core/registro.dart` | PR #69 (`877c8eb`) |
| **S6** Inventario de datos y aviso de privacidad | José Eduardo Casarrubias | `docs/permisos.md` (§4), `docs/distribucion/politica-privacidad.md` | `2643dea`, `f8fd78c`, PR #32 |
| **S8** Auditoría de dependencias | José Eduardo Casarrubias | `docs/dependencias.md` | `427a00d`. Apoyo: Gael (PR #91, #106) |
| **P1** Cámara o galería: foto reducida y validada, ligada al reporte | Gael Castañeda (`GaelCast9`) | `apps/mobile/lib/capacidades/servicio_foto.dart`, `apps/mobile/lib/core/validacion_imagen.dart` | PR #80, #105. Validación por magic bytes: Victor Brito, PR #61 (`bc713f1`). Primera versión: `7ee8a05` |
| **P2** Ubicación en primer plano con zona manual | José Eduardo Casarrubias | `apps/mobile/lib/capacidades/servicio_ubicacion.dart` | `7ee8a05` |
| **P3** Recordatorio local y permiso en contexto | José Eduardo Casarrubias | `apps/mobile/lib/notificaciones/servicio_notificaciones.dart` | PR #6 (`16efe15`, `6019c09`) |
| **O1** Biometría | José Eduardo Casarrubias | `apps/mobile/lib/capacidades/servicio_biometria.dart` | `7ee8a05`. Apoyo: Gael, PR #109 |
| **O2** Escáner de códigos de barras | Gael Castañeda (`GaelCast9`) | `apps/mobile/lib/capacidades/lector_qr_page.dart` | PR #71, #75, #109. El servicio base, `servicio_qr.dart`, es de José Eduardo (`7ee8a05`) |
| **O7** Contacto y WhatsApp | José Eduardo Casarrubias | `apps/mobile/lib/capacidades/servicio_contacto.dart` | `7ee8a05`. Apoyo: Gael, PR #109 |
| **O10** Compartir | José Eduardo Casarrubias | `apps/mobile/lib/capacidades/servicio_compartir.dart` | `7ee8a05` |
| **O6** Avisos push de las alertas (FCM) | Gael Castañeda (`GaelCast9`) | `apps/api/src/servicios/avisosServicio.js`, `apps/mobile/lib/notificaciones/servicio_avisos_push.dart` | PR #108 (`d3dd9fb`, `c94710c`) |
| API en Docker, despliegue en Oracle y monitoreo | Gael Castañeda (`GaelCast9`) | `apps/api/Dockerfile`, `apps/api/despliegue/`, `.github/workflows/salud-api.yml` | PR #96, #97, #102 |
| App móvil: APK en Release y paridad con la web | Sergio Garduño (`kuisser116`) | `.github/workflows/apk.yml`, `apps/mobile/lib/web/` | `992fc0a`, PR #114 |
| Web: aplicación, ofertas reales, PWA | Sergio Garduño (`kuisser116`) | `apps/web/js/app/`, `apps/web/sw.js` | PR #34, #38, #55 |
| Web: sistema visual y responsive | Diego Adir Mesino (`PanAdir`) | `apps/web/css/` | PR #11 y los commits `feat(ui)` del 2026-11-12 |
| Reglas del repositorio, hook, plantillas, accesibilidad base y changelog | Victor Brito (`VictorBrito13`) | `.githooks/`, `scripts/check.sh`, `docs/plantillas/`, `CHANGELOG.md` | `11797e5`, `7d77739`, `07295d1`, PR #10 (`644af77`). El monorepo base y `AGENTS.md` son de Sergio (`3ea5a58`) |
| QA manual y expediente de distribución | Josué Rosales (`Josue-rg`) | `docs/qa.md`, `docs/reporte-qa.md`, `docs/distribucion/` | PR #15, #16, #58 |
| Documentación al día (`docs/`, README, bitácora) | Gael Castañeda (`GaelCast9`) | `docs/`, `README.md` | PR #110, #111; 68 commits en `docs/` |

Propuesta derivada del historial de commits el 2026-12-09; el equipo la
confirma antes de la defensa. Criterio: quien escribió la primera versión de la
ruta (`git log --diff-filter=A`) o quien concentra sus commits (`git log
--format=%an -- <ruta>`), con los apoyos anotados. Dos advertencias: la primera
versión de las capacidades del dispositivo (P2, O1, O7, O10, S1, S6) es de una
sola persona y, si el equipo prefiere repartirlas, cada cambio de responsable
debe ir con un commit propio de quien la asume; y el historial de las últimas
dos semanas lo concentra la cuenta `GaelCast9` (coordinación y arreglos de
auditoría), por lo que ahí se anotó solo lo que es suyo de origen.

## Instalar el APK

Descarga el APK de la Release más reciente
(<https://github.com/DMI-2026/offer-tracker/releases/latest>), ábrelo en el
teléfono Android y permite «instalar apps de origen desconocido». El APK de CI
va firmado con una llave de pruebas generada en cada compilación; si ya tenías
una versión con otra firma (por ejemplo, una compilación de depuración o una
Release anterior), desinstálala antes de instalar. El APK de release usa la API de
producción (`https://cazaofertas.duckdns.org`) sin configuración. El
procedimiento de firma real y los hashes están en `docs/distribucion/README.md`.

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
