# offer-tracker · cazaofertas

Aplicación que compara precios de un producto entre varias tiendas y avisa cuando el precio baja, para que una persona decida su compra en segundos.

Proyecto integrador del equipo 5 de 10.º C, Desarrollo Móvil Integral.

## Roles del equipo

| Rol | Persona |
| --- | --- |
| Líder del equipo | Victor Javier Brito Vega |
| Coordinación del repositorio | Victor Javier Brito Vega |
| Documentos | Gael Castañeda Beltrán |
| Documentos | Josué Rosales García |
| Documentos | José Eduardo Casarrubias Aleman |
| App móvil | PanAdir |
| Backend | Sergio Jhoel Garduño Cruz |
| Revisión | José Eduardo Casarrubias Aleman |

Los roles rotan en la semana 9.

## Cómo correr

Requisitos: Flutter estable, Node.js 20 o posterior y Git Bash en Windows.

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
    flutter run --dart-define=API_BASE_URL=https://TU-SERVIDOR

La app usa el proyecto Firebase `offer-tracker-10c`. Email/Password debe estar
habilitado en Authentication y las reglas se publican desde `apps/mobile` con
`firebase deploy --only firestore:rules`. La configuración pública de Android
se versiona; nunca agregues llaves de servicio ni contraseñas. Las capturas y
el reporte de pruebas están en `docs/evidencias/firebase/` y `docs/pruebas.md`.

Sustituye la URL por el origen HTTPS de Express accesible desde el teléfono.
Para probar en Android por USB con el servidor local, inicia Express con
`npm ci` y `npm start` desde `apps/api`. Desde `apps/mobile`, ejecuta
`adb reverse tcp:3000 tcp:3000` y después `flutter run`. En debug la app usa
`localhost:3000`. Busca «audífonos» para comparar las tres ofertas del catálogo
de prueba. Para probar el reintento, detén Express, busca otra vez y vuelve
a iniciarlo antes de tocar «Reintentar».

Para conocer los endpoints disponibles, consulta `apps/api/README.md`.

## Verificación antes de cada commit

Al clonar, activa el hook del repositorio una sola vez:

    git config core.hooksPath .githooks

Después ejecuta desde macOS, Linux o Git Bash en Windows:

    ./scripts/check.sh
