# offer-tracker · cazaofertas

Aplicación que compara precios de un producto entre varias tiendas y avisa cuando el precio baja, para que una persona decida su compra en segundos.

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

App web (catálogo y comparador):

    cd apps/web
    python3 -m http.server 8095

Abre `http://localhost:8095`. El módulo web comparte el contrato de datos con
la API y sus pruebas viven en `apps/web/tests/`:

    cd apps/web
    node --test tests/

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

Backend (Node + Express): ver `apps/api/README.md`.

## Comandos de verificación

    ./scripts/check.sh
    cd apps/api && node --test
    cd apps/web && node --test tests/

El hook pre-commit ejecuta `./scripts/check.sh` antes de cada commit.
