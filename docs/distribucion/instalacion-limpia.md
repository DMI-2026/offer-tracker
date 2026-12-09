# Instalación limpia y verificación (H5/H7)

> **Nota 2026-12-09:** este informe es la prueba de la etapa 1.0.0 en emulador (APK debug). La versión entregable actual es `3.2.2+11` (ver `README.md` de esta carpeta); su instalación limpia en teléfono físico está pendiente y se registra en la sección 6 de ese README.

> Fecha: 2026-11-28 · Rama: `dev` · Responsable: José Eduardo Casarrubias Aleman.
> Evidencia: `docs/evidencias/permisos/` (capturas adjuntas en el PR).

## Datos del artefacto probado

| Campo | Valor |
| --- | --- |
| Tipo | APK debug (instalación limpia funcional) |
| Versión | `1.0.0+1` |
| API usada | `http://10.0.2.2:3300` (emulador Android → host) |
| SHA-256 | `D4451CB3A9C26CAF58806AEFCE4659E417F896462CEE9F8CB16B2E2B5672A10C` |
| Tamaño | Ver `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk` |
| Dispositivo | Emulador Pixel 8a API 35 (`emulator-5558`) |
| Comando de build | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:3300` |

## Procedimiento ejecutado

```bash
adb -s emulator-5558 shell pm clear mx.edu.utez.cazaofertas
adb -s emulator-5558 install -r apps/mobile/build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5558 shell monkey -p mx.edu.utez.cazaofertas \
  -c android.intent.category.LAUNCHER 1
```

## Resultado

| Paso | Resultado |
| --- | --- |
| Instalación sobre app sin datos | ✅ `Success` |
| Primer arranque | ✅ Onboarding, paso 1: «Compara en segundos» |
| Onboarding | ✅ Tres pasos; botón «Siguiente» y opción «Omitir» |
| Pantalla de acceso | ✅ «Inicia sesión», «Crear una cuenta» y «¿Olvidaste tu contraseña?» |
| API desde el emulador | ✅ Búsqueda `audifonos` devolvió 3 ofertas: Mercado Libre $450, Amazon $499, Liverpool $520 |
| Firebase Auth | ✅ Registro/inicio de sesión verificados en la consola y en logs del dispositivo |
| Firestore | ✅ Reglas probadas en emulador: 7/7 |

## Notas

- El APK de **release firmado** y el AAB están documentados en `docs/distribucion/README.md` con sus hashes. La instalación limpia de esta ficha usó debug porque entonces el release exigía una API HTTPS pública que aún no existía. Desde D-11 (2026-12-06) la API está en `https://cazaofertas.duckdns.org` y el APK de release la usa por defecto sin `--dart-define` (`lib/core/api_url.dart`); falta repetir esta ficha con el release.
- La evidencia definitiva en **dispositivo físico** de los tres estados de permisos queda pendiente según H6; el emulador sirve para desarrollar, no como evidencia final.

## Comandos para reproducir

```bash
cd apps/mobile
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:3300
adb devices -l
adb -s <ID> shell pm clear mx.edu.utez.cazaofertas
adb -s <ID> install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s <ID> shell monkey -p mx.edu.utez.cazaofertas \
  -c android.intent.category.LAUNCHER 1
```
