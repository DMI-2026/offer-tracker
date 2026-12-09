# CONVENCIONES (docs/06-convenciones.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| C-01 | Una rama por tema desde `dev`: `<prefijo>/<n>-<tema>` | Todos sobre main | Cada cambio se revisa y se revierte por separado |
| C-02 | Commits en imperativo con prefijo `feat:`, `fix:`, `docs:`, `chore:` | Mensajes libres | El historial se lee como lista de cambios |
| C-03 | Una persona aprueba el PR de otra; fusiona la coordinación | Autofusionarse | La revisión es parte de la calificación |
| C-04 | Verificación con `./scripts/check.sh`; el hook pre-commit lo ejecuta | Verificar a mano | Un solo comando revisa todo igual para todos |
| C-05 | Regla: un bug corregido llega con la prueba que lo habría detectado | Arreglar sin prueba | Evita que el error vuelva |
| C-06 | Prohibido subir secretos; configuración de Firebase sí | Todo en variable de entorno | El cliente necesita identificar el proyecto |
| C-07 | Leer las decisiones y aprobar un plan breve antes de cambiar código | Empezar a programar sin revisar el alcance | Evita contradecir documentos o repetir trabajo |
| C-08 | Traducir excepciones de Firebase a fallas del dominio antes del ViewModel | Mostrar códigos técnicos en la interfaz | La UI conserva mensajes claros y se prueba sin red |
| C-09 | Autorizar escrituras con `editores/{uid}` y reglas versionadas | Confiar en botones ocultos o en un campo del perfil | La seguridad se aplica en la nube y nadie se otorga su propio rol |
| C-10 | Fijar overrides de `path_provider_foundation` y `shared_preferences_foundation` en Windows | Actualizar a las versiones nuevas | Sus hooks de `objective_c` fallan con espacios en la ruta; se documenta en `docs/dependencias.md` |
| C-11 | Conservar `package:flutter/material.dart` con `ignore` puntual de línea en Flutter 3.47+ | Migrar a `package:material_ui` | Mantiene compatibilidad con instalaciones Flutter <3.47 sin silenciar deprecaciones de widgets |
| C-12 | Una sola fuente de límites y validaciones: `apps/web/js/dominio/validacion.js`, reexportada por la API y replicada en `lib/core/validacion.dart` | Reglas separadas por app | Un dato aceptado en un cliente no debe ser rechazado en otro; las pruebas verifican la paridad |
| C-13 | La web se carga con un único módulo ES (`js/main.mjs`) que importa los módulos en orden; sin bundler | Etiquetas `<script>` sueltas | El orden de dependencias deja de ser implícito y se evita el `ReferenceError` por variables globales |
| C-14 | (Reemplazada por C-18) Las reglas de Firestore no se endurecen en esta entrega; la app y la API compensan longitudes y rangos | Cambiar reglas y romper documentos existentes | Se documenta el hueco en `SECURITY.md` y se cubre con pruebas de reglas que describen el comportamiento actual |
| C-15 | Las fotos de reporte se validan por magic bytes (la app solo sube JPEG) y por tamaño (`LimitesApp.fotoMaxBytes` = 300 000 bytes, después de reducirlas a 1024 px y calidad 60) antes de subirlas a `fotos/{reporteId}` en Firestore y de copiarlas al teléfono; si pasan del tope se avisa «La foto pesa demasiado; acércate más o elige otra» sin romper la pantalla. La ruta de la copia local (`fotos_reportes/{uid}/{id}.jpg`) se arma solo con ids que pasan `^[A-Za-z0-9_-]{1,128}$`. Actualizada por D-17: antes (D-13) aceptaba JPEG/PNG/WebP de hasta 5 MB y no subía nada | Confiar en la extensión, subir fotos grandes o armar la ruta con el nombre del archivo elegido | Un archivo renombrado no entra a la nube ni al almacenamiento de la app, el tope de 300 000 bytes (~400 000 en base64) cabe en el límite de 450 000 caracteres de las reglas y un id con `/`, `\` o `..` no puede escribir fuera de `fotos_reportes/` (path traversal) |
| C-16 | Crear o editar reportes exige `email_verified == true` en las reglas; leer y borrar lo propio no (#39). Es la única excepción a C-14 | Confiar solo en la app o dejar escribir a cuentas sin verificar | Frena el abuso con cuentas desechables sin invalidar documentos existentes: no cambia qué datos son válidos, solo quién puede escribirlos |
| C-17 | El analizador de Flutter corre con `strict-casts`, `strict-inference` y `strict-raw-types`; sin `// ignore` generales (#51) | Solo `flutter_lints`, que deja pasar `dynamic` implícito | Los datos de Firestore llegan como `dynamic`: un cast implícito mal hecho falla en ejecución, no al compilar |
| C-18 | Las reglas de Firestore aplican los mismos límites que la app y la API: longitudes de texto, precio máximo, latitud/longitud en rango, `creado` en ISO 8601; desde D-13 el reporte no acepta `foto_url` y desde D-17 acepta `con_foto` solo si es booleano; `fotos/{id}` exige exactamente `uid`, `datos` (hasta 450 000 caracteres), `tipo` (`image/jpeg`) y `creado`. Reemplaza a C-14 | Mantener C-14 y confiar solo en el cliente | Un cliente modificado escribía cualquier cosa con la configuración pública. Solo afecta escrituras nuevas; un reporte anterior con `foto_url` se lee igual y al editarlo la app borra ese campo |
| C-19 | Los repositorios de Firestore de la app se prueban con `fake_cloud_firestore` (y `mock_exceptions` para fallos en documentos), solo en `dev_dependencies`; el emulador queda para las reglas (#52) | Emulador para todo, o dobles a mano de `Query` | El emulador pide Java y tarda; `Query` es `@sealed` y un doble a mano no revisa el documento guardado. El doble en memoria corre en `flutter test` y en el hook |
| C-20 | En `rules-tests` se aplican `npm audit fix`, la última `firebase-tools` y `overrides` solo dentro de la misma major; las alertas restantes del árbol de `firebase-tools` se aceptan como riesgo de herramienta de desarrollo | `npm audit fix --force` (baja a `firebase-tools` 13 y `firebase` 9) u `overrides` a otras majors | Son dependencias que no se distribuyen; forzar majors puede romper el emulador sin que lo note ninguna prueba. Se revisa con cada versión de `firebase-tools` (`docs/dependencias.md`) |
| C-21 | Las alertas creadas desde la app exigen correo verificado para crear o editar (borrar no) y un ID de ranura `{uid}_0` a `{uid}_49`; la app usa la primera ranura libre | Contar alertas con un documento contador por usuario, o dejar la app sin tope | Las reglas no pueden contar documentos y un contador exige transacciones que la app y la API tendrían que mantener; la ranura en el ID da el mismo tope de 50 que la API sin estado extra |
| C-22 | Reglas de los avisos push (2026-12-07): `dispositivos/{uid}` solo lo lee, crea, actualiza y borra su dueño, con `keys().hasOnly(['token','plataforma','actualizado'])`, token de 20 a 4096 caracteres, plataforma `android` o `ios` y `actualizado` con `fechaIso`; `avisos/{id}` tiene `allow read, write: if false`, solo la API con Admin SDK. No exigen correo verificado | Dejar `dispositivos` legible por cualquier cuenta con sesión, o exigir correo verificado para guardar el token | Con el token cualquiera podría mandar avisos si tuviera una credencial de FCM: solo lo necesita su dueño. El token no permite escribir datos de otros, así que verificar el correo no protege nada y dejaría sin avisos a quien aún no verifica |
| C-23 | Reglas de las fotos de reportes (2026-12-09, D-17): `fotos/{id}` solo se lee o borra si `resource.data.uid == request.auth.uid`; crear o reemplazar exige correo verificado (como el reporte, C-16), un id de ranura `{uid}_0` a `{uid}_99` (`ranuraDeReporte`), que `reportes/{id}` exista y sea del mismo `uid`, los cuatro campos exactos (`keys().hasOnly` y `hasAll`), `datos` de 1 a 450 000 caracteres, `tipo == image/jpeg`, `creado` en ISO 8601 y el `uid` sin cambiar al reemplazar. Borrar la foto no exige que el reporte exista, porque la app borra primero el reporte | Permitir leer cualquier `fotos/*` con sesión, o crear sin comprobar el reporte | Una foto sin reporte o de otra cuenta no puede escribirse ni leerse; el tope de tamaño evita llenar un documento (límite de Firestore de 1 MiB). Las 13 pruebas de `apps/mobile/rules-tests` cubren cada caso | 2026-12-09 |

## Organización del repositorio

```
apps/mobile/  app Flutter: pantallas, estado, pruebas y reglas de Firestore (rules-tests/)
apps/api/     backend Node + Express: rutas, servicios, pruebas y despliegue (Docker)
apps/web/     web estática (HTML, CSS y JS sin compilación) con sus pruebas
docs/         alcance, producto, integraciones, arquitectura, datos y convenciones
scripts/      check.sh (verifica todo el proyecto) y actualizar-ofertas.mjs (feed)
```

## Patrones de diseño seleccionados

- **Repository:** la app lee los productos por una interfaz `RepositorioProductos` que la prueba reemplaza por un doble, para no depender de la red.
- **Estado con ChangeNotifier:** una clase de estado por pantalla; la vista solo dibuja.
- **Servicio en el backend:** la ruta de Express solo valida y llama a un servicio; la lógica de comparación vive en el servicio y se prueba sin levantar el servidor.

## Patrones de código

- Flutter: una carpeta por funcionalidad (`lib/busqueda/`, `lib/ficha/`, `lib/alertas/`), cada una con su pantalla, su estado y su prueba.
- Backend: `src/rutas/`, `src/servicios/`, `src/db/`; nombres en español y variables en camelCase.
- Formato obligatorio: `dart format lib test` en `apps/mobile` antes de cada commit (`check.sh` falla si cambia algo).

## Estrategia de testing

- Flutter: `flutter test` — widget tests de cada pantalla y pruebas de la clase de estado.
- Backend: `node --test` — pruebas de los servicios con respuestas simuladas de la fuente de precios, Firestore y FCM falsos.
- Web: `node --test` en `apps/web` — lógica y vistas con un DOM mínimo falso.
- Reglas de Firestore: `npm run test:emulador` en `apps/mobile/rules-tests` (emulador, Java 21; job `reglas` de CI).
- Totales por suite: `docs/pruebas.md`.
- Si falla algo, el commit no entra (C-04).

## Flujo de Git

1. Abrir un issue del tema.
2. Actualizar `dev` y crear una rama por tema desde ahí: `<prefijo>/<n>-<tema>`
   (`feat/`, `fix/`, `docs/`, `chore/` o `test/`).
3. Hacer commits pequeños, uno por tema, con el prefijo correcto.
4. Abrir un PR hacia `dev`; lo aprueba otra persona y la coordinación lo fusiona.
5. Nunca se hace push directo a `main` ni se fusiona un PR sin revisión.
6. Antes de pedir revisión, si `dev` avanzó, hacer rebase de la rama sobre `dev`.

## Al clonar

```
git clone git@github.com:DMI-2026/offer-tracker.git
cd offer-tracker
git config core.hooksPath .githooks
./scripts/check.sh
```
