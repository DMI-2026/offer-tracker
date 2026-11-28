# Reporte de pruebas (docs/pruebas.md)

Última ejecución: 2026-11-27 · rama `feat/29-capacidades-dispositivo`.
Cobertura previa de Firebase: `docs/evidencias/firebase/README.md`.

## Comandos y resultado

| Comando | Dónde | Resultado |
| --- | --- | --- |
| `flutter analyze` | `apps/mobile` | `No issues found!` (0 avisos) |
| `flutter test` | `apps/mobile` | 42 pruebas, 42 en verde |
| `npm --prefix rules-tests test` con el emulador de Firestore | `apps/mobile` | 6 pruebas de reglas (requiere emulador) |
| `node --test` | `apps/api` | 15 pruebas, 15 en verde |
| `node --test` | `apps/web` | 31 pruebas, 31 en verde |
| `flutter build apk --debug` | `apps/mobile` | APK generado |
| `./scripts/check.sh` | raíz | `OK`: format, analyze, Flutter, API y web |

## Pruebas automatizadas de esta entrega

| Archivo | Qué cubre |
| --- | --- |
| `test/sesion/auth_controller_test.dart` | Validación de correo, contraseña y nombre: si el dato es inválido no se llama a Firebase. |
| `test/sesion/firebase_errores_test.dart` | Cada código de Firebase Auth se convierte en la falla del dominio correcta. |
| `test/sesion/puerta_sesion_test.dart` | Registro que llega al inicio, sesión guardada que entra sin login y credenciales incorrectas que se avisan sin salir de la pantalla. |
| `test/nube/ofertas_nube_controller_test.dart` | `permission-denied` con mensaje de rol, traducción de códigos, y alta de oferta ordenada por producto. |
| `test/ayudas/fakes_firebase.dart` | Dobles de `AuthRepository` y `RepositorioOfertasNube` para no depender de la red. |
| `rules-tests/firestore.rules.test.js` | Cuenta normal: lee pero no escribe. Editor: escribe ofertas válidas. Nadie borra. Perfil limitado a `correo` y `nombre`. El dueño hace CRUD de su reporte; otra cuenta no puede leerlo, editarlo ni borrarlo. |
| `test/capacidades/capacidades_test.dart` | Estados del permiso, normalización y validación del QR, URL `wa.me` sin permisos y negación permanente con alternativa. |
| `test/reportes/reportes_controller_test.dart` | Validación del formulario, subida de foto, guardado con ubicación, mensaje de `permission-denied` y borrado de reporte con su foto. |
| `test/reportes/reportes_page_test.dart` | Formulario con todos los botones de capacidad; diálogo de permiso bloqueado con «Abrir ajustes» y alternativa de galería. |
| `test/integracion/flujo_principal_test.dart` | Integración del flujo principal: iniciar sesión → publicar reporte con foto y ubicación → listar con el uid correcto. |

## Prueba manual en dispositivo

Las capturas y el detalle están en `docs/evidencias/firebase/README.md`:
registro, inicio de sesión, sesión que se conserva al reiniciar la app, perfil
`usuarios/{uid}`, intento rechazado de una cuenta sin rol y escritura aceptada
al agregar el UID a `editores/{uid}`.

## Cómo reproducir

```bash
./scripts/check.sh

cd apps/mobile
firebase emulators:exec --only firestore --project offer-tracker-10c-rules-test \
  "npm --prefix rules-tests test"
```
