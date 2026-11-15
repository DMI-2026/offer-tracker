# offer-tracker · cazaofertas

Aplicación que compara precios de un producto entre varias tiendas y avisa cuando el precio baja, para que una persona decida su compra en segundos.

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

Backend (Node + Express): ver apps/api/README.md

## Verificación antes de cada commit

    ./scripts/check.sh
