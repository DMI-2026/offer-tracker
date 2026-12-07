# apps/mobile

App Flutter de Cazaofertas. Cómo se prepara y se prueba: ver el `README.md` de
la raíz (`flutter pub get`, `flutter analyze`, `flutter test`).

## URL de la API (`API_BASE_URL`)

La app no lee `.env`: la URL de la API se fija al compilar con
`--dart-define=API_BASE_URL=<url>` (`lib/core/api_url.dart`, D-11).

| Compilación | Sin `API_BASE_URL` | Con `API_BASE_URL` |
|---|---|---|
| Depuración | `http://localhost:3000` (con `adb reverse tcp:3000 tcp:3000` en un teléfono) | La dada; acepta `https`, o `http` solo para `localhost` y `10.0.2.2` (emulador de Android) |
| Release | `https://cazaofertas.duckdns.org` (servidor de Oracle) | La dada; solo `https` |

Una URL que no cumple esas reglas no tumba el arranque: las búsquedas en línea
muestran su error. Ejemplos:

    flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
    flutter build apk --release --dart-define=API_BASE_URL=https://OTRO-SERVIDOR

`API_BASE_URL` no es una variable de la API (`apps/api/.env.example`): la API
escucha en `PORT`.
