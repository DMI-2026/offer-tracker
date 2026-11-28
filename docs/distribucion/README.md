# Distribución (docs/distribucion/README.md)

> Expediente de liberación de Cazaofertas. Hito H7 (7–11 dic de 2026).
> El keystore, sus contraseñas y cualquier credencial de tienda **nunca** se
> versionan. Aquí solo se registra el procedimiento y el resultado verificable.

## 1. Versión

| Campo | Valor |
| --- | --- |
| Versión publicada | `1.0.0+1` (`apps/mobile/pubspec.yaml`) |
| Commit deRelease | Pendiente de fijar en `main` |
| Fecha de build | Pendiente |
| Nombre del artefacto | `cazaofertas-1.0.0+1.apk` / `cazaofertas-1.0.0+1.aab` |

Regla: cada build publicado incrementa `BUILD` y se etiqueta
`v1.0.0+<BUILD>` sobre `main`.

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

`android/app/build.gradle.kts` lee ese archivo si existe; si no, compila en modo
debug sin firma. `.gitignore` ya excluye `*.jks`, `key.properties` y `*.aab`.

## 3. Comandos de build

```bash
cd apps/mobile
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release          # APK firmado
flutter build appbundle --release    # AAB firmado
```

## 4. Hash y verificación (registrar después de compilar)

| Artefacto | SHA-256 | Tamaño | Resultado |
| --- | --- | --- | --- |
| APK release | Pendiente | Pendiente | Pendiente |
| AAB release | Pendiente | Pendiente | Pendiente |

```bash
# Windows (PowerShell)
Get-FileHash -Algorithm SHA256 build\app\outputs\flutter-apk\app-release.apk
Get-FileHash -Algorithm SHA256 build\app\outputs\bundle\release\app-release.aab
```

## 5. Modos de distribución

### Interna

1. Instalar el APK en un dispositivo limpio (sin datos previos de la app):
   `adb install -r app-release.apk`.
2. Verificar: arranque, login, búsqueda con red, modo avión, foto, ubicación y
   notificación local.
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
| Dispositivo | Pendiente |
| SO | Pendiente |
| Versión instalada | Pendiente |
| Hash verificado | Pendiente |
| Resultado | Pendiente |

## 7. Notas

- La compilación release usa el mismo código que las pruebas; no se desactivan
  asserts ni se muestran mensajes técnicos (S5).
- Las reglas de Firestore y Storage se publican desde `apps/mobile` con
  `firebase deploy --only firestore:rules,storage` antes de la instalación limpia.
