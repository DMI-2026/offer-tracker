# offer-tracker · cazaofertas

Aplicación que compara precios de un producto entre varias tiendas y avisa cuando el precio baja, para que una persona decida su compra en segundos.

https://dmi-2026.github.io/offer-tracker/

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
