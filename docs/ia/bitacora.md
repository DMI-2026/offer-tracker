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

## Plantilla para la siguiente entrega

```md
### AAAA-MM-DD · Hn — <tema>

- **Herramienta:** <asistente y modelo>
- **Prompt (resumen):** <intención, sin credenciales>
- **Resultado:** <archivos y comandos de verificación>
- **Declaración:** <qué hizo la IA, quién revisó y ejecutó en vivo>
```
