# Bitácora de prompts de IA (docs/ia/bitacora.md)

> Nivel 4 — IA completa. Uso libre de asistentes con bitácora y declaración por
> entrega. **Nunca se ingresaron credenciales, llaves ni datos personales reales.**
> Responsable de la bitácora: José Eduardo Casarrubias Aleman.

## Formato de cada entrada

| Campo | Contenido |
| --- | --- |
| Fecha / hito | `AAAA-MM-DD · Hn` |
| Herramienta | Asistente y modelo usados |
| Prompt (resumen) |_intención_, no texto secreto |
| Resultado | Qué se entregó y cómo se verificó |
| Declaración | Qué parte fue generada/asistida y quién la revisó en vivo |

## Entradas

### 2026-11-15 · H4 — Firebase Auth y Firestore (PR #26)

- **Herramienta:** asistente de código integrado en el editor.
- **Prompt (resumen):** «Integra registro, inicio, cierre y persistencia de sesión
  con Firebase Auth; guarda el perfil en `usuarios/{uid}`; crea un repositorio de
  ofertas en Firestore con reglas de mínimo privilegio; traduce los errores a
  fallas del dominio y agrega pruebas y evidencias».
- **Resultado:** `apps/mobile/lib/sesion/`, `apps/mobile/lib/nube/`,
  `apps/mobile/firestore.rules`, `docs/evidencias/firebase/`. Verificado con
  `flutter analyze`, 29 pruebas Flutter, 4 pruebas de reglas en emulador y
  `node --test` (15).
- **Declaración:** código y documentación asistidos por IA; revisados y ejecutados
  por José Eduardo Casarrubias Aleman; `kuisser116` aprobó el PR.

### 2026-11-15 · Nivelación T3 (PR #22)

- **Herramienta:** asistente de código.
- **Prompt (resumen):** «Crea una pantalla con estados de carga, error y datos
  usando `Resultado<T>`, un repositorio falso con cinco ofertas y pruebas de
  widget; agrega capturas y declaración de IA».
- **Resultado:** `apps/mobile/lib/nivelacion_t3/`, `docs/evidencias/t3/`,
  `docs/ia-t3.md` (declaración específica de la entrega).
- **Declaración:** generado con asistencia; verificado con `flutter test` (22 en
  ese momento). Declaración adicional en `docs/ia-t3.md`.

### 2026-11-14 · QA de la web (PR #16)

- **Herramienta:** asistente de código para revisión estática.
- **Prompt (resumen):** «Revisa el árbol de `apps/web`, ejecuta las pruebas y
  registra hallazgos con severidad en `docs/reporte-qa.md`».
- **Resultado:** `docs/qa.md` (checklist de 20 pasos) y `docs/reporte-qa.md`
  con QA-01 a QA-06.
- **Declaración:** análisis asistido; la corrida manual la ejecuta Josué Rosales García.

### 2026-11-27 · Integración y reparación de la web (rama `completar-hitos`)

- **Herramienta:** OpenCode con modelo Hy4 (asistente de terminal).
- **Prompt (resumen):** «Revisa los PR abiertos, compara visualmente `main` y
  `dev`, quédate con el mejor frontend, corrige los problemas y comprueba contra
  el enunciado qué falta; después integra todo en `main` y continúa con lo que
  falta».
- **Resultado:** fusión de PR #22, #24, #26 y `dev` en `main` (commit `7f49b`);
  creación de `js/app.js` y `js/iconos.js`, corrección de módulos para navegador
  y Node, cierre de QA-01 a QA-05, resolución de conflictos de documentación.
  Verificado con `flutter analyze`, 31 pruebas Flutter, 15 API, 31 web y
  `./scripts/check.sh` → `OK`; revisión DOM/consola en navegador sin errores.
- **Declaración:** código y documentación generados con asistencia; el propio
  usuario ejecutó y aprobó la integración directa a `main`. No se usaron
  credenciales ni datos personales reales en el asistente.

### 2026-11-27 · Capacidades del dispositivo y cierre de hitos (en curso)

- **Herramienta:** OpenCode con modelo Hy4.
- **Prompt (resumen):** «Ayuda a hacer lo que falta del proyecto: cámara/galería,
  ubicación, biometría, QR, compartir, contacto, pruebas y documentos de
  distribución».
- **Resultado:** servicios detrás de interfaces para foto (P1), ubicación (P2),
  biometría (O1), QR (O2), WhatsApp (O7) y compartir (O10); entidad `reportes`
  con CRUD en Firestore y fotos en Storage con reglas por dueño; recuperación de
  contraseña (F1) y `flutter_secure_storage` (S1); 42 pruebas Flutter en verde y
  `./scripts/check.sh` → `OK`. Se corrigió un conflicto de dependencias en
  Windows fijando `path_provider_foundation: 2.5.1` para evitar hooks de
  `objective_c` en rutas con espacios.
- **Declaración:** código y documentación generados con asistencia; cada
  responsable debe ejecutar y explicar en vivo su capacidad antes de la defensa
  (criterio H7). No se usaron credenciales ni datos personales reales.

### 2026-11-28 · H5/H6 — F3, S4, F7, S8 y rediseño web

- **Herramienta:** OpenCode con modelo Hy4.
- **Prompt (resumen):** «Ayúdame con todo lo demás para dejar el proyecto al
  100 y después haz un rediseño: me gustaba como estaba la app del PR #8;
  llévalo a la web».
- **Resultado:** proveedor de precios configurable por entorno con timeout y
  respaldo (F3); verificación de `verifyIdToken` en Express con filtrado por uid
  (S4); `connectivity_plus` y caché del último resultado con aviso offline (F7);
  auditoría de dependencias y `.env.example` sin secretos (S3/S8); validaciones
  reforzadas en `alertasServicio` (F5). La web se recoloreó con los tokens del
  tema Flutter (tinta `#102A43`, verde `#13A874`, lima `#DDF8A6`, crema
  `#F5F7F2`, radios de 18 px). Verificado: 45 pruebas Flutter, 21 API, 31 web,
  `./scripts/check.sh` → `OK` y consola del navegador sin errores.
- **Declaración:** código, pruebas y documentación generados con asistencia;
  el responsable de cada módulo debe ejecutarlo y explicarlo en vivo. No se
  introdujeron credenciales reales ni datos personales.

### 2026-11-28 · H6 — Animaciones y microinteracciones

- **Herramienta:** OpenCode con modelo Hy4.
- **Prompt (resumen):** «Implementa animaciones y microinteracciones: skeleton
  shimmer, pull-to-refresh, transición Hero, histórico animado y feedback al
  guardar, en Flutter y web».
- **Resultado:** skeleton con brillo animado, `RefreshIndicator`, ficha nueva
  con transición Hero desde la tarjeta, gráfico de 30 días dibujado con
  `CustomPainter` animado, confirmación con check elástico y feedback háptico;
  en la web: shimmer mientras cargan las imágenes, View Transitions al cambiar
  de pestaña, contador animado y soporte de `prefers-reduced-motion`. 47 pruebas
  Flutter en verde y `./scripts/check.sh` → `OK`.
- **Declaración:** código y pruebas generados con asistencia; los responsables
  deben ejecutarlos y explicarlos en vivo. Sin credenciales ni datos reales.

### 2026-11-28 · H6 — Funcionalidades extras

- **Herramienta:** OpenCode con modelo Hy4.
- **Prompt (resumen):** «Haz todas las funcionalidades nuevas posibles y quiero
  ver cómo queda todo al terminar».
- **Resultado:** modo oscuro persistente, onboarding de tres pasos, entidad
  `alertas/{id}` con CRUD y reglas por dueño, voz→búsqueda con `speech_to_text`,
  orden por cercanía usando la ubicación y documentación del push FCM pendiente
  de credenciales. 55 pruebas Flutter en verde y `./scripts/check.sh` → `OK`.
- **Declaración:** código y pruebas generados con asistencia; cada responsable
  debe ejecutarlos y explicarlos en vivo. Sin credenciales ni datos personales.

### 2026-11-28 · H6 — Favoritos en la nube, cuatro estados (F6) y pulido de modo oscuro

- **Herramienta:** Antigravity (asistente integrado en el editor).
- **Prompt (resumen):** «Revisa lo nuevo del repositorio y completa el módulo de
  favoritos con cuatro estados explícitos, confirmación al eliminar, accesos
  rápidos en Inicio/Búsqueda y corrección de contraste en modo oscuro».
- **Resultado:** `apps/mobile/lib/favoritos/`, `apps/mobile/firestore.rules`
  (`favoritos/{id}`), mejoras de estados y contraste oscuro en `inicio_page.dart`,
  `busqueda_page.dart`, `detalle_oferta_page.dart`, `alertas_page.dart` y
  `cuenta_nube_page.dart`, más pruebas en `test/favoritos/`.
- **Declaración:** asistido por IA; revisado y verificado por Diego Adir Mesino
  Escobar (PanAdir). Sin credenciales ni datos personales reales.

### 2026-12-05 · H6/H7 — Alineación documental de base de datos y capa `src/db` (D-10)

- **Herramienta:** Antigravity (asistente integrado en el editor).
- **Prompt (resumen):** «Revisa la coherencia de base de datos entre los documentos
  y la app (Firebase vs PostgreSQL) e implementa una capa unificada para que no
  existan contradicciones».
- **Resultado:** decisiones `D-10`, `I-05`, `A-05` y `M-06` actualizadas en
  `docs/01-alcance.md`, `docs/03-integraciones.md`, `docs/04-arquitectura.md` y
  `docs/05-datos.md`. La documentación se integró por separado (PR propio); la
  capa `apps/api/src/db/alertasRepositorio.js` se integró después con correcciones
  de revisión (esquema de la app, lectura desde Firestore y respuesta tras la
  escritura; ver M-07).
- **Declaración:** asistido por IA; revisado y verificado por Diego Adir Mesino
  Escobar (PanAdir). Sin credenciales ni datos personales reales.

### Entregas del 2026-12-05 al 2026-12-09 (asistente Claude)

> Las entradas siguientes se reconstruyeron el 2026-12-09 a partir del historial
> de commits y de los PR fusionados (`git log --since=2026-12-05`, `gh pr list
> --state merged`). Son resúmenes de la intención de cada entrega, no los textos
> literales de las conversaciones. No se ingresaron credenciales, llaves ni datos
> personales reales en ninguna.

### 2026-12-05 · H6 — Auditoría de seguridad de la API, las reglas y la CI

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Audita el repositorio contra los issues abiertos y el
  enunciado: valida las entradas, que los errores no revelen si una cuenta
  existe, exige correo verificado, endurece la configuración de producción de
  la API y las reglas de Firestore, y haz que la CI corra las pruebas».
- **Resultado:** PR #60 (firma solo en release), #61 (fotos por magic bytes),
  #62 (correo verificado para reportes), #63 (CI con `check.sh` y pruebas de
  reglas), #64 (login sin enumeración de cuentas), #65 (API endurecida), #66
  (permisos mínimos por job del cron), #81 (límites de las reglas, C-18) y #94
  (alertas con correo verificado y tope de 50, C-21). Verificado con
  `./scripts/check.sh`, `node --test` en `apps/api` y las pruebas de reglas en
  el emulador (`npm run test:emulador` en `apps/mobile/rules-tests`).
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-05 · H6 — Auditoría de la web y de la app móvil (accesibilidad, estructura, pruebas, App Check)

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Revisa la web y la app Flutter: accesibilidad,
  contraste y teclado; divide las pantallas largas en widgets; endurece el
  analizador; lee Firestore de forma tolerante y registra fallos sin datos
  personales; agrega las pruebas que faltan y activa App Check».
- **Resultado:** PR #69 (lectura tolerante y registro sin PII), #70 y #77
  (accesibilidad en web y Flutter), #71 (estructura de `lib/`), #72 (higiene
  de la web), #75 (analizador estricto, C-17), #76 (revisión del manifest del
  release), #82 (App Check con Play Integrity y DeviceCheck), #83 a #85
  (pruebas de API, Flutter y web) y #87 a #90 y #93 (cuenta, historial de
  precios, datos honestos y «Mantener sesión iniciada»). Verificado con
  `flutter analyze`, `flutter test`, `node --test` en `apps/api` y en
  `apps/web`, y `./scripts/check.sh`.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-06 · H7 — API en Docker y servidor de Oracle detrás de Caddy (D-11)

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Prepara la API para correr en un contenedor Docker en
  la máquina de Oracle detrás del Caddy que ya existe, con HTTPS, usuario sin
  privilegios, variables por entorno y la llave de servicio fuera del
  repositorio; deja los pasos de instalación y actualización documentados».
- **Resultado:** PR #96: `apps/api/Dockerfile`, `apps/api/despliegue/`
  (compose, Caddyfile, timer de ofertas), `docs/despliegue-oracle.md` y la
  decisión D-11 en `docs/01-alcance.md`, con `apps/api/test/despliegue.test.js`.
  El documento registra también el endurecimiento del servidor (paquetes al día,
  `fail2ban`, SSH solo con llave) y la API corre con la llave fuera de la
  imagen. Verificado con `node --test` en `apps/api` y la comprobación de
  `/api/salud` descrita en el documento.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9). El acceso al servidor y la llave de
  servicio no se compartieron con el asistente.

### 2026-12-06 · H7 — Web con íconos fijos y conexión a la API

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Haz que la web y la app usen la API del servidor de
  Oracle, arregla los íconos fijos que dejaron de verse y pule el encabezado».
- **Resultado:** PR #97 (la web y la app apuntan a la API de producción:
  `apps/web/js/config.js`, `apps/mobile/lib/core/api_url.dart`, con sus
  pruebas) y PR #98 (íconos y encabezado en `apps/web`). Verificado con
  `node --test` en `apps/web` y `flutter test`.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-06 · H7 — Tareas de la consola de Firebase, correos y D-12

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Escribe una guía paso a paso de lo que hay que aplicar
  en la consola de Firebase (reglas, dominio autorizado, política de
  contraseñas, plantillas de correo), registra lo aplicado y, como Firebase
  bloquea editar las plantillas, documenta la decisión».
- **Resultado:** PR #95 (correos de cuenta en español y página propia de
  acción), #99 (`docs/tareas-consola.md`) y #101 (decisión D-12 y pendientes
  cerrados). El estado aplicado en la consola lo registró Diego Adir Mesino
  Escobar (PR #100 y #112). Verificado con `./scripts/check.sh`.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9), salvo los registros de consola, que son de
  Diego Adir Mesino Escobar (PanAdir).

### 2026-12-06 · H7 — Monitoreo de la API

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Vigila `/api/salud` cada 15 minutos con GitHub Actions
  y avisa si la API deja de responder».
- **Resultado:** `.github/workflows/salud-api.yml` (PR #102, con `cron` y
  `workflow_dispatch`) y la sección «Monitoreo» de `docs/despliegue-oracle.md`.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-06 · H7 — Arreglos de la auditoría de la API, la web y el perfil

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Corrige lo que salió de la segunda auditoría: errores de
  la API sin detalles internos, historial real, ranuras de alertas, perfil
  `usuarios/{uid}` al registrarse desde la web, y los fallos de la web».
- **Resultado:** PR #103 (perfil creado por la API, M-08), #104 (errores sin
  detalles, historial real, ranuras C-21 y sin catálogo falso en producción),
  #106 (`tar` en las pruebas de reglas) y #107 (arreglos de la web).
  Verificado con `node --test` en `apps/api` (180 pruebas) y en `apps/web`
  (226), según `docs/pruebas.md`.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-06 · H7 — La foto del reporte se guarda solo en el teléfono (D-13)

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «El proyecto no tiene bucket de Storage y crearlo exige
  el plan de pago: quita Firebase Storage y guarda la foto reducida en el
  directorio privado de la app, con la ruta armada solo con ids validados».
- **Resultado:** PR #105 (`apps/mobile/lib/capacidades/servicio_foto.dart`,
  `apps/mobile/firestore.rules` sin `foto_url`, sin `storage.rules`), decisión
  D-13 y nota en `docs/permisos.md`. Verificado con `flutter test`,
  `flutter analyze` y las pruebas de reglas en el emulador.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-07 · H7 — Avisos push de las alertas por FCM (D-15)

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Haz que la API revise cada 30 minutos las alertas
  contra las ofertas del día y mande un aviso push al teléfono cuando una llegue
  al precio objetivo; la app guarda el token en `dispositivos/{uid}` y lo borra
  al cerrar sesión o apagar los avisos; en las pruebas FCM es un doble».
- **Resultado:** PR #108: `apps/api/src/servicios/avisosServicio.js`,
  `apps/mobile/lib/notificaciones/servicio_avisos_push.dart`,
  `dialogo_avisos.dart`, reglas de `dispositivos/{uid}` y la sección «Avisos
  push de alertas» de `docs/despliegue-oracle.md`. Verificado con
  `node --test` en `apps/api`, `flutter test` y las pruebas de reglas. No se
  llamó a FCM real en las pruebas.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-07 · H7 — Arreglos de la app móvil tras la auditoría

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Corrige las fallas encontradas al revisar la app
  (biometría, contacto, lector de códigos, flujos de permiso, navegación) y
  quita “Ordenar por cercanía”, que usaba coordenadas inventadas (D-16)».
- **Resultado:** PR #109 (`277aeb6`): 19 correcciones en `apps/mobile/lib/`
  con sus pruebas. Verificado con `flutter analyze` y `flutter test`.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-07 · H7 — Documentación de App Check con la llave de release

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Documenta cómo se registra la llave de release en App
  Check y la segunda ronda de tareas de consola, sin escribir llaves ni rutas
  personales».
- **Resultado:** PR #110 (`docs/tareas-consola.md`, `SECURITY.md`,
  `CHANGELOG.md`). La compilación y publicación del APK en una Release de
  GitHub (`.github/workflows/apk.yml`, PR #114) las hizo Sergio Jhoel Garduño
  Cruz (`kuisser116`); su declaración de IA, si la hubo, la confirma él.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9), solo en lo que corresponde al PR #110.

### 2026-12-07 · H7 — Documentación al día con el código

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Compara los documentos con el código y corrige lo que
  ya no sea cierto: totales de pruebas, dependencias, hallazgos de auditoría,
  avisos push, foto local y la web solo con `ofertas.json`».
- **Resultado:** PR #111 (`docs/pruebas.md` con 747 pruebas automatizadas,
  `docs/estado.md`, `docs/dependencias.md`, `docs/permisos.md`, `SECURITY.md`,
  `CHANGELOG.md` y los documentos 01 a 06). Verificado con `./scripts/check.sh`
  y con los totales corridos de nuevo.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

### 2026-12-09 · H7 — Foto del reporte en la nube (D-17) y documentos de la rúbrica (en curso)

- **Herramienta:** asistente Claude de Anthropic en Claude Code.
- **Prompt (resumen):** «Reemplaza la foto local de D-13 por una foto del
  reporte que se sube a Firestore y solo puede leer su dueño; y deja en el
  README la tabla de responsables por capacidad y esta bitácora al día para
  la rúbrica».
- **Resultado:** la decisión D-17 y su implementación van en otra rama del
  mismo día y se registrarán aquí con el número de su PR cuando se fusione;
  esta rama (`docs/118-rubrica`) solo cambia `README.md`,
  `docs/ia/bitacora.md`, `docs/planeacion/README.md` y `CHANGELOG.md`.
- **Declaración:** asistido por IA; ejecutado, revisado y verificado en vivo por
  Gael Castañeda Beltrán (GaelCast9).

> **Nota:** la declaración de cada entrada debe confirmarla cada integrante para
> sus propias entradas. Las entradas anteriores a 2026-12-05 conservan su
> declaración original. Las de este bloque nombran a quien ejecutó y revisó el
> trabajo según el historial; si otro integrante participó, debe agregar su
> nombre o su propia entrada antes de la defensa.

## Plantilla para la siguiente entrega

```md
### AAAA-MM-DD · Hn — <tema>

- **Herramienta:** <asistente y modelo>
- **Prompt (resumen):** <intención, sin credenciales>
- **Resultado:** <archivos y comandos de verificación>
- **Declaración:** <qué hizo la IA, quién revisó y ejecutó en vivo>
```
