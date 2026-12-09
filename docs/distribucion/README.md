# Distribución (docs/distribucion/README.md)

> Expediente de liberación de Cazaofertas. Hito H7 (7–11 dic de 2026).
> El keystore, sus contraseñas y cualquier credencial de tienda **nunca** se
> versionan. Aquí solo se registra el procedimiento y el resultado verificable.

## 1. Versión

| Campo | Valor |
| --- | --- |
| Versión publicada | `2.1.0+3` (`apps/mobile/pubspec.yaml`; `versionName` 2.1.0, `versionCode` 3) |
| Commit de release | Rama `chore/119-release` sobre `dev` (después del PR #117); etiqueta `v2.1.0` |
| Fecha de build | 2026-12-09 |
| Nombre de los artefactos | `cazaofertas-2.1.0-arm64.apk` y `cazaofertas-2.1.0+3.aab` (Release `v2.1.0` en GitHub) |
| Certificado firmante | `CN=Cazaofertas, OU=DMI-2026, O=UTEZ, C=MX` · SHA-256 `B7A43F9385DA651A5C6B820411716B64D60112A13DE8817022C6824E41BB3F03` |

Regla: cada build publicado incrementa `BUILD` (el número tras el `+`) y se
etiqueta `v<SemVer>` en GitHub. La versión que ve la persona en Ajustes viene
de `lib/version_app.dart`; `test/version_app_test.dart` falla si no coincide con
`pubspec.yaml`.

### Dos tipos de APK en Releases

| Release | Firma | Para qué sirve |
| --- | --- | --- |
| `v2.1.0` (y las siguientes `v*`) | Llave estable del equipo (arriba), guardada fuera del repositorio | **La que se instala y se entrega.** Actualiza sobre la anterior sin desinstalar |
| `apk-*` (flujo `apk.yml`) | Llave **temporal** generada en cada ejecución de CI | Solo pruebas rápidas. No se entrega ni se publica en tienda; cambiar entre una `apk-*` y una `v*` exige desinstalar primero (otra firma) |

## 2. Firma (fuera del repositorio)

```bash
# Una sola vez, en la máquina del responsable de publicación
keytool -genkey -v -keystore ~/cazaofertas-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias cazaofertas
```

Crear `apps/mobile/android/key.properties` **fuera del control de versiones** con:

```properties
storeFile=/RUTA/FUERA/DEL/REPO/cazaofertas-release.jks
storePassword=<secreto local>
keyAlias=cazaofertas
keyPassword=<secreto local>
```

`android/app/build.gradle.kts` lee ese archivo. Si no existe, el build de
**release** falla con un mensaje claro para no firmar con la llave debug; el
build de debug no lo necesita. `.gitignore` ya excluye `*.jks`, `*.keystore` y
`key.properties`.

## 3. Comandos de build

```bash
cd apps/mobile
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64   # APK firmado
flutter build appbundle --release                              # AAB firmado
```

## 4. Hash y verificación (registrar después de compilar)

| Artefacto | SHA-256 | Tamaño | Resultado |
| --- | --- | --- | --- |
| APK release arm64 `cazaofertas-2.1.0-arm64.apk` | `9885249da075d8f5fde3919a80e7bbc4d5cdf27bbaa15d0a508306cd1b41c48f` | 36.8 MB | Compilado y firmado; `apksigner verify` OK (firmante `B7A4…3F03`, versión 2.1.0 código 3) |
| AAB release `cazaofertas-2.1.0+3.aab` | `70fff551fe25ccc17208a94870c88b80b540f7465ec1ba0c5b11089483131c34` | 65.6 MB | Compilado y firmado con la misma llave (`keytool -printcert -jarfile`: `B7:A4:3F:93:…:BB:3F:03`) |

Los hashes también están en `SHA256.txt` dentro de la Release `v2.1.0`. El
APK es solo arm64 (los teléfonos Android actuales); el AAB incluye todas las
arquitecturas para la tienda.

```bash
# Windows (PowerShell)
Get-FileHash -Algorithm SHA256 build\app\outputs\flutter-apk\app-release.apk
Get-FileHash -Algorithm SHA256 build\app\outputs\bundle\release\app-release.aab
```

## 5. Modos de distribución

### Interna

1. Instalar el APK en un dispositivo limpio (sin datos previos de la app):
   `adb install -r app-release.apk`.
2. Verificar: arranque, login, búsqueda con red, modo avión, foto (se ve con
   «Ver foto» y se sube a tu cuenta: tras reinstalar sigue disponible), ubicación, lector de códigos y notificación local.
3. Registrar hash, versión, modelo de dispositivo, Android/iOS y resultado.

### Privada

1. Subir el AAB a la pista de **pruebas internas o cerradas** de Google Play.
2. Si no hay cuenta de publicador disponible, documentar aquí el procedimiento
   completo y dejar el AAB listo para entrega; no se intentó publicar.

### Pública

Expediente listo para enviar:

- [ ] Ficha y descripción del producto.
- [ ] Ícono 512×512 y capturas (móvil y tablet).
- [ ] Clasificación de contenido.
- [ ] Formulario de Seguridad de los datos coherente con `docs/permisos.md`.
- [ ] URL de la política de privacidad (la política simplificada vive en Ajustes).
- [ ] iOS y AppGallery documentados (no se compilaron en este cuatrimestre).

## 6. Evidencia de instalación limpia

| Campo | Valor |
| --- | --- |
| Dispositivo | Pendiente (lo registra quien lo instale en un teléfono físico, junto con la evidencia de P1 y P2 en sus tres estados) |
| SO | Pendiente |
| Versión instalada | Esperada: `2.1.0 (3)` en Ajustes > Acerca de |
| Hash verificado | Pendiente (comparar con la tabla de la sección 4) |
| Resultado | Pendiente |

Antes de instalar: desinstalar cualquier APK anterior (las de `apk-*` y la
`apk-2026-12-07` tienen otra firma y Android no las actualiza encima).

## 7. Notas

- La compilación release usa el mismo código que las pruebas; no se desactivan
  asserts ni se muestran mensajes técnicos (S5).
- Las reglas de Firestore se publican desde `apps/mobile` con
  `firebase deploy --only firestore:rules` antes de la instalación limpia
  (no hay reglas de Storage: la foto va en Firestore, D-17; esta ronda incluye `ranuraDeReporte`, `con_foto` y `fotos`).
