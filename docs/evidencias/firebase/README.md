# Evidencias de Firebase Auth y Firestore

Fecha: 2026-11-15 · Issue #25 · Rama `feat/25-firebase-auth-firestore`.

Proyecto Firebase `offer-tracker-10c` (plan gratuito, Firestore en `nam5`),
app Android `mx.edu.utez.cazaofertas`. Email/Password habilitado en
Authentication. Las reglas de `apps/mobile/firestore.rules` se publicaron con
`firebase deploy --only firestore:rules` y se probaron contra el emulador y
contra el proyecto real.

## Capturas

Tomadas en el emulador Pixel 8a (Android 15) con el APK de depuración del
commit de esta rama. El correo, el UID y la contraseña de la cuenta de
prueba no se guardan en el repositorio.

| Archivo | Qué demuestra |
| --- | --- |
| `01-registro.png` | Formulario de registro con nombre, correo y contraseña validados. |
| `02-inicio-sesion.png` | Inicio de sesión con correo y contraseña ya registrados. |
| `03-sesion-iniciada.png` | Sesión activa: la app entra directo al inicio con la cuenta creada. |
| `04-sesion-persistente.png` | Se cerró el proceso (`am force-stop`) y al abrir otra vez la app sigue la sesión, sin volver al login. |
| `05-perfil-usuarios-uid.png` | Perfil `usuarios/{uid}` en Firestore: nombre y correo de la cuenta, y lectura autenticada de `ofertas`. |
| `06-permiso-denegado.png` | La misma cuenta, sin estar en `editores`, recibe `permission-denied` al intentar guardar. |
| `07-escritura-editor.png` | Al agregar el UID a `editores/{uid}` la escritura se permite y la oferta aparece en la lista. |

## Documentos en Firestore

`firestore-documentos.json` es la lectura real del proyecto (sin llaves de
servicio: se usó la sesión del CLI de Firebase) al terminar la prueba. El
correo y el UID de la cuenta editora se reemplazaron por
`<correo-cuenta-evidencia>` y `<uid-cuenta-evidencia>`: un UID con permiso
de editor no debe quedar publicado junto con su correo.

- `usuarios/{uid}`: `correo` y `nombre`. Solo lo crea y lee su dueño.
- `editores/{uid}`: habilitación de escritura. Nadie la escribe desde la app.
- `ofertas/{id}`: `producto`, `tienda`, `precio_centavos`, `moneda`, `activa`.

## Pruebas en rojo y luego en verde

`pruebas-rojo-verde.md` guarda la salida de `flutter test` antes y después de
cada arreglo: se rompe a propósito una pieza (mutación controlada) para ver la
prueba fallar, se restaura el código y se ve en verde. Cubre la traducción de
errores de Auth, el mensaje 403 de Firestore, las validaciones del controlador
de sesión y la puerta con registro.

## Prueba de reglas en el emulador

```bash
cd apps/mobile
firebase emulators:exec --only firestore --project offer-tracker-10c-rules-test \
  "npm --prefix rules-tests test"
```

Resultado: 4 de 4 pruebas en verde (cuenta normal denegada al escribir, editor
autorizado, borrado siempre denegado y perfil limitado a `correo` y `nombre`).
