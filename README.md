# offer-tracker · cazaofertas

Aplicación que compara precios de un producto entre varias tiendas y avisa cuando el precio baja, para que una persona decida su compra en segundos.

## Roles del equipo

| Rol | Persona |
| --- | --- |
| Coordinación del repositorio | Sergio Jhoel Garduño Cruz (@kuisser116) |
| Documentos | José Eduardo Casarrubias Aleman (@LaloAleman18) |
| App móvil | PanAdir (@PanAdir) |
| Backend | Sergio Jhoel Garduño Cruz |
| Revisión | José Eduardo Casarrubias Aleman |

Los roles rotan en la semana 9.

## Cómo correr

App móvil (Flutter):

    cd apps/mobile
    flutter pub get
    flutter analyze
    flutter test
    flutter run

Backend (Node + Express): ver apps/api/README.md

## Verificación antes de cada commit

    ./scripts/check.sh
