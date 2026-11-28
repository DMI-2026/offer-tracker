# Pruebas en rojo y luego en verde

Fecha: 2026-11-15 · Rama `feat/25-firebase-auth-firestore`.

Cada bloque rompe a propósito una pieza del código (mutación controlada),
ejecuta las pruebas que la vigilan y muestra que **fallan**; después se restaura
el código y se ve **verde**. Sirve para comprobar que las pruebas detectan el
error y no pasan por casualidad.

## Traducción de errores de Firebase Auth

Archivo mutado: `lib/sesion/auth_failure.dart`. Todos los códigos caen en `AuthDesconocida`, así que el login deja de avisar «Correo o contraseña incorrectos.»

### Rojo (con la mutación)

```
00:00 +0: loading C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/firebase_errores_test.dart
00:00 +0: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/firebase_errores_test.dart: traduce los códigos de Firebase Auth a fallas de la app
00:00 +0 -1: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/firebase_errores_test.dart: traduce los códigos de Firebase Auth a fallas de la app [E]
  Expected: Type:<CredencialesInvalidas>
    Actual: Type:<AuthDesconocida>
  invalid-credential
  
  package:matcher                                     expect
  package:flutter_test/src/widget_tester.dart 473:18  expect
  test\sesion\firebase_errores_test.dart 19:7         main.<fn>
  
00:01 +0 -1: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart: registrarse desde el login lleva al inicio
00:02 +1 -1: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart: una sesión guardada entra directo al inicio
00:02 +2 -1: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart: credenciales incorrectas se avisan sin salir del login
00:02 +3 -1: Some tests failed.

Failing tests:
  C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/firebase_errores_test.dart: traduce los códigos de Firebase Auth a fallas de la app
```

### Verde (código restaurado)

```
00:00 +0: loading C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/firebase_errores_test.dart
00:00 +0: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/firebase_errores_test.dart: traduce los códigos de Firebase Auth a fallas de la app
00:00 +1: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart: registrarse desde el login lleva al inicio
00:02 +2: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart: una sesión guardada entra directo al inicio
00:02 +3: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart: credenciales incorrectas se avisan sin salir del login
00:02 +4: All tests passed!
```

## Mensaje de permiso denegado (403) en Firestore

Archivo mutado: `lib/nube/repositorio_ofertas_nube.dart`. `permission-denied` deja de traducirse a `PermisoNube` y se pierde el mensaje que explica el rol.

### Rojo (con la mutación)

```
00:00 +0: loading C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/nube/ofertas_nube_controller_test.dart
00:00 +0: permission-denied se traduce a un mensaje de rol
00:00 +1: traduce los códigos principales de Firestore
00:00 +1 -1: traduce los códigos principales de Firestore [E]
  Expected: <Instance of 'PermisoNube'>
    Actual: <Instance of 'NubeDesconocida'>
     Which: is not an instance of 'PermisoNube'
  
  package:matcher                                     expect
  package:flutter_test/src/widget_tester.dart 473:18  expect
  test\nube\ofertas_nube_controller_test.dart 25:5    main.<fn>
  
00:00 +1 -1: crear guarda la oferta y la deja ordenada por producto
00:00 +2 -1: Some tests failed.

Failing tests:
  C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/nube/ofertas_nube_controller_test.dart: traduce los códigos principales de Firestore
```

### Verde (código restaurado)

```
00:00 +0: loading C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/nube/ofertas_nube_controller_test.dart
00:00 +0: permission-denied se traduce a un mensaje de rol
00:00 +1: traduce los códigos principales de Firestore
00:00 +2: crear guarda la oferta y la deja ordenada por producto
00:00 +3: All tests passed!
```

## Validaciones del controlador de sesión

Archivo mutado: `lib/sesion/auth_controller.dart`. Se acepta cualquier correo, así que la validación deja de bloquear la llamada a Firebase.

### Rojo (con la mutación)

```
00:00 +0: loading C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/auth_controller_test.dart
00:00 +0: un nombre de una letra no llama a Firebase
00:00 +1: un correo inválido no llama a Firebase
00:00 +1 -1: un correo inválido no llama a Firebase [E]
  Expected: false
    Actual: <true>
  
  package:matcher                                     expect
  package:flutter_test/src/widget_tester.dart 473:18  expect
  test\sesion\auth_controller_test.dart 38:5          main.<fn>
  
00:00 +1 -1: Some tests failed.

Failing tests:
  C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/auth_controller_test.dart: un correo inválido no llama a Firebase
```

### Verde (código restaurado)

```
00:00 +0: loading C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/auth_controller_test.dart
00:00 +0: un nombre de una letra no llama a Firebase
00:00 +1: un correo inválido no llama a Firebase
00:00 +2: All tests passed!
```

## Puerta de sesión con registro

Archivo mutado: `lib/sesion/auth_controller.dart`. El registro responde «bien» pero no crea la sesión, así que la app se queda en el login en lugar de abrir el inicio.

### Rojo (con la mutación)

```
<asynchronous suspension>
(elided one frame from package:stack_trace)

This was caught by the test expectation on the following line:
  file:///C:/Users/Lalo%20Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart line 39
The test description was:
  registrarse desde el login lleva al inicio
════════════════════════════════════════════════════════════════════════════════════════════════════
00:01 +0 -1: registrarse desde el login lleva al inicio [E]
  Test failed. See exception logs above.
  The test description was: registrarse desde el login lleva al inicio
  
00:01 +0 -1: una sesión guardada entra directo al inicio
00:01 +1 -1: credenciales incorrectas se avisan sin salir del login
00:01 +2 -1: Some tests failed.

Failing tests:
  C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart: registrarse desde el login lleva al inicio
```

### Verde (código restaurado)

```
00:00 +0: loading C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/sesion/puerta_sesion_test.dart
00:00 +0: registrarse desde el login lleva al inicio
00:01 +1: una sesión guardada entra directo al inicio
00:01 +2: credenciales incorrectas se avisan sin salir del login
00:01 +3: All tests passed!
```

## Verificación final completa

```
00:03 +26: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/widget_test.dart: al escribir muestra la consulta y sus ofertas
00:03 +27: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/widget_test.dart: informa cuando el catálogo no tiene coincidencias
00:03 +28: C:/Users/Lalo Aleman/Documents/ChatGPT/Lalo/offer-tracker-firebase/apps/mobile/test/widget_test.dart: reintenta la misma consulta y se recupera de un fallo
00:04 +29: All tests passed!
```

Al terminar, `git status --short` solo muestra este documento: el código del
repositorio es el bueno.
