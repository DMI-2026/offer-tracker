# Reporte de pruebas (docs/pruebas.md)

Última ejecución: 2026-11-28 · rama `feat/34-favoritos-estados-ui`.
Cobertura previa de Firebase: `docs/evidencias/firebase/README.md`.

## Comandos y resultado

| Comando | Dónde | Resultado |
| --- | --- | --- |
| `flutter analyze` | `apps/mobile` | `No issues found!` (0 avisos) |
| `flutter test` | `apps/mobile` | 61 pruebas, 61 en verde |
| `npm --prefix rules-tests test` con el emulador de Firestore | `apps/mobile` | 7 pruebas de reglas, 7 en verde (ejecutadas 28-nov) |
| `node --test` | `apps/api` | 21 pruebas, 21 en verde |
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
| `test/busqueda/repositorio_con_cache_test.dart` | El último resultado se guarda y se devuelve si la red falla; sin caché se propaga el error. |
| `test/busqueda/busqueda_offline_test.dart` | Sin conexión aparece el aviso y la lista guardada, con botón de reintento (F7). |
| `apps/api/test/proveedorPrecios.test.js` | F3: sin URL usa respaldo, con URL envía credencial y valida, rechaza ofertas inválidas y avisa si el proveedor falla. |
| `apps/api/test/apiIntegracion.test.js` | S4: sin token responde 401 y las alertas se filtran por el uid del token. |
| `test/ficha/detalle_oferta_page_test.dart` | Ficha con comparativa, histórico determinista de 30 días y acción de reportar (animaciones Hero y gráfico). |
| `test/onboarding/onboarding_test.dart` | Tres pasos del onboarding y marca de «ya visto». |
| `test/alertas/alertas_controller_test.dart` | Alta, edición, pausa y baja de alertas/búsquedas guardadas con repositorio falso. |
| `test/busqueda/servicio_cercania_test.dart` | Orden por cercanía usando la ubicación, sin mutar la lista original. |
| `test/busqueda/servicio_voz_test.dart` | Voz→texto con servicio disponible y sin micrófono. |
| `test/diseno/tema_app_test.dart` | Tema claro/oscuro y persistencia de la preferencia. |
| `test/favoritos/favoritos_controller_test.dart` | Validación, guardado, alternancia, aislamiento por `uid` y recuperación tras error en Favoritos. |
| `test/favoritos/favoritos_page_test.dart` | Cuatro estados de `FavoritosPage` (carga, error con reintento, vacío y datos con confirmación al quitar) y acciones rápidas de `InicioPage`. |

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
