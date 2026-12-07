# Auditoría de dependencias (S8)

> Revisión: 2026-11-28. Objetivo: dependencias vigentes, publisher verificado y
> ninguna descontinuada. Los valores se toman de `pubspec.yaml`,
> `apps/api/package.json` y `flutter pub outdated`.

## 1. Flutter (`apps/mobile`)

| Paquete | Versión fijada | Publisher | Uso / decisión |
| --- | --- | --- | --- |
| `firebase_core` | ^4.2.0 | Google | Inicialización de Firebase; vigente dentro del rango. |
| `firebase_auth` | ^6.1.1 | Google | F1; se mantuvo por compatibilidad con `firebase_core` 4.x. |
| `cloud_firestore` | ^6.0.3 | Google | F2 y reglas por identidad. |
| `firebase_messaging` | ^16.7.1 | Google | Avisos push de alertas (D-05, P3; 2026-12-07): token del teléfono y mensajes de FCM. Es la versión que resuelve con `firebase_core` 4.x; agrega `WAKE_LOCK` y `c2dm.permission.RECEIVE` al manifiesto fusionado (`docs/permisos.md`). |
| `flutter_local_notifications` | 22.3.3 | Dexterx | P3; fijada porque 23.x cambia la API de programación. |
| `flutter_timezone` | ^5.1.1 | Dexterx | Zona horaria de recordatorios. |
| `permission_handler` | 12.0.1 | Baseflow | Tres estados de permiso. |
| `geolocator` | ^14.0.1 | Baseflow | P2 en primer plano. |
| `image_picker` | ^1.2.4 | Flutter | P1 con selector del sistema; la foto se guarda solo en el teléfono (D-13). |
| `local_auth` | ^3.0.2 | Flutter | O1; API vigente (sin `useErrorDialogs`). |
| `mobile_scanner` | ^7.5.0 | Alexandre Moura / fluttercommunity | O2 en vivo. |
| `path_provider` | ^2.1.5 | Flutter | P1: directorio privado de la app para la foto del reporte (D-13). Ya llegaba como transitiva; se declara porque el código la importa. |
| `share_plus` | ^13.3.1 | Flutter | O10 con `SharePlus.instance`. |
| `url_launcher` | ^6.3.3 | Flutter | O7 (`wa.me`). |
| `flutter_secure_storage` | ^11.2.0 | Julian Steenbuck | S1: uid en Keystore/Keychain. |
| `connectivity_plus` | ^7.3.2 | Flutter | F7: detección de red. |
| `http` | ^1.6.0 | Dart | Cliente Express con timeout. |
| `uuid` | ^4.6.0 | Dart | Identificadores de reporte. |
| `shared_preferences` | ^2.5.6 | Flutter | Preferencias locales de Ajustes. |
| `firebase_app_check` | ^0.4.9 | Google | #39: Play Integrity / DeviceCheck. |

Solo para pruebas (`dev_dependencies`, no entran al APK):

| Paquete | Versión fijada | Publisher | Uso / decisión |
| --- | --- | --- | --- |
| `flutter_lints` | ^4.0.0 | Flutter | Reglas del analizador (C-17). |
| `fake_cloud_firestore` | ^4.4.0 | atn832 (wafrat.com) | Firestore en memoria para probar los repositorios (C-19, #52). |
| `mock_exceptions` | ^0.8.2 | atn832 (wafrat.com) | Inyecta fallos en documentos del Firestore falso (C-19). |

`fake_cloud_firestore` baja `equatable` (transitiva de `flutter_timezone`) de
3.0.0 a 2.1.0, dentro del rango que acepta `flutter_timezone`.

### Excepciones documentadas (overrides)

```yaml
dependency_overrides:
  path_provider_foundation: 2.5.1
  shared_preferences_foundation: 2.5.4
```

Motivo: las versiones nuevas introducen `objective_c` con hooks de *native
assets* que fallan en rutas de Windows con espacios (p. ej.
`C:\Users\Nombre Apellido\...`). Las versiones fijadas son estables, siguen siendo
mantenidas por Flutter y no están descontinuadas. Al ejecutar en macOS/Linux se
pueden retirar los overrides y actualizar.

`flutter pub outdated` reporta versiones más nuevas disponibles; se registran
como **mejora pendiente**, no como bloqueo: subirlas de major antes de la
defensa podría romper F1/F2/P1–P3. La decisión C-10 queda registrada en
`docs/06-convenciones.md`.

## 2. Node (`apps/api`)

| Paquete | Versión | Publisher | Uso |
| --- | --- | --- | --- |
| `express` | ^4.21.2 | Express.js | Rutas y middleware. |
| `firebase-admin` | ^14.5.1 | Google | S4: `verifyIdToken` y Firestore de alertas (#67) con la API modular; exige Node 22. |

`npm audit`: 0 vulnerabilidades en la última ejecución.

## 2b. Node (`apps/mobile/rules-tests`, solo pruebas de reglas)

| Paquete | Versión | Publisher | Uso |
| --- | --- | --- | --- |
| `@firebase/rules-unit-testing` | ^6.0.0 | Google | Contextos con y sin sesión contra el emulador. |
| `firebase` | ^13.0.0 | Google | Cliente que usa `rules-unit-testing` (peer). |
| `firebase-tools` | 15.38.1 (exacta) | Google | `emulators:exec` para Firestore. |

Nada de esto llega a la app, a la web ni a la API: solo corre en la máquina
de quien prueba y en el job `reglas` de CI.

`npm audit` (2026-12-07): quedan **14 moderadas y ninguna alta**, todas
dentro del árbol de `firebase-tools` (`glob`, `minimatch`, `uuid`,
`@opentelemetry/core` y quienes las arrastran).

- `npm audit fix` (2026-12-05) quitó la crítica de `websocket-driver` y otras
  de `archiver`/`gaxios`.
- `firebase-tools` está en 15.38.1, la última publicada.
- `overrides` sube `@grpc/grpc-js` de `@firebase/firestore` de 1.9.16 a
  ^1.14.7 (misma major; la 1.9 tenía una alta).
- `overrides` sube `tar` de 7.5.24 a ^8.1.4 (2026-12-07): era la única alta
  (GHSA-p96f-8xj2-g85p). Es cambio de major, pero las 29 pruebas de reglas
  pasan en el emulador y en el job `reglas` de CI con el cambio.
- Lo que queda solo se arregla con majors que `firebase-tools` no declara
  (`glob` 13, `minimatch` 11) o bajando a `firebase-tools` 13 y `firebase` 9,
  que es lo que propone `npm audit fix --force` y rompería el emulador. Se
  acepta como riesgo de herramienta de desarrollo (C-20): no llega a la app,
  la web ni la API. Se revisa cuando salga una versión nueva de
  `firebase-tools`.

## 3. Cómo verificar

```bash
cd apps/mobile
flutter pub outdated
flutter pub deps --style=compact | Select-String publisher  # o revisar pub.dev

cd ../../apps/api
npm audit
npm outdated

cd ../mobile/rules-tests
npm audit
npm run test:emulador   # requiere Java 21
```

## 4. Estado

- ✅ Publishers verificados en pub.dev / npm.
- ✅ Sin paquetes descontinuados en uso.
- ✅ Credenciales fuera del repositorio (`.env.example` sin valores reales).
- 🟡 Actualización de majors pendiente por estabilidad y compatibilidad Windows.
