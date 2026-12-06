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
| `firebase_storage` | ^13.6.1 | Google | P1: fotos por dueño. |
| `flutter_local_notifications` | 22.3.3 | Dexterx | P3; fijada porque 23.x cambia la API de programación. |
| `flutter_timezone` | ^5.1.1 | Dexterx | Zona horaria de recordatorios. |
| `permission_handler` | 12.0.1 | Baseflow | Tres estados de permiso. |
| `geolocator` | ^14.0.1 | Baseflow | P2 en primer plano. |
| `image_picker` | ^1.2.4 | Flutter | P1 con selector del sistema. |
| `local_auth` | ^3.0.2 | Flutter | O1; API vigente (sin `useErrorDialogs`). |
| `mobile_scanner` | ^7.5.0 | Alexandre Moura / fluttercommunity | O2 en vivo. |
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

## 3. Cómo verificar

```bash
cd apps/mobile
flutter pub outdated
flutter pub deps --style=compact | Select-String publisher  # o revisar pub.dev

cd ../../apps/api
npm audit
npm outdated
```

## 4. Estado

- ✅ Publishers verificados en pub.dev / npm.
- ✅ Sin paquetes descontinuados en uso.
- ✅ Credenciales fuera del repositorio (`.env.example` sin valores reales).
- 🟡 Actualización de majors pendiente por estabilidad y compatibilidad Windows.
