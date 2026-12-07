# Planeación del proyecto (docs/planeacion/README.md)

> Documento de planeación de la Unidad I, actualizado al cierre de la Unidad II.
> Fuente: `proyecto-integrador_enunciado.pdf`, secciones 7 y 8.
> Equipo 5 de 10.º C · Desarrollo Móvil Integral · UTEZ.

## 1. Caso y alcance

**Cazaofertas**: comparador de precios entre tiendas. El usuario busca un producto,
compara ofertas, guarda favoritos, crea alertas de bajada de precio y reporta una
oferta real con foto y ubicación de la tienda. Los datos personales (cuenta,
ubicación y alertas; la foto se queda en el teléfono) justifican autenticación,
nube y permisos restringidos.

Entregables: app Flutter (`apps/mobile`), API Express (`apps/api`), web de
demostración (`apps/web`) y evidencia en `docs/`.

## 2. Estrategia de versionamiento

- **SemVer + número de build:** `MAJOR.MINOR.PATCH+BUILD` en
  `apps/mobile/pubspec.yaml` (`version:`) y en `package.json` de cada app.
  - `MAJOR`: cambio de caso o de arquitectura.
  - `MINOR`: nueva funcionalidad (capacidad del dispositivo, entidad, pantalla).
  - `PATCH`: corrección que no cambia contratos.
  - `BUILD`: entero monótono por compilación publicada.
- **Tags:** `v<MAJOR>.<MINOR>.<PATCH>+<BUILD>` sobre `main` cuando se libera.
- **Ramas:**
  - `main`: único estado publicable. Nunca se edita directamente; solo PR o
    merge de integración autorizado por coordinación.
  - `dev`: integración del equipo. De ahí salen las ramas de trabajo.
  - `feat/<n>-<tema>`, `fix/<n>-<tema>`, `docs/<n>-<tema>`: una rama por issue.
  - `integracion/<tema>`: fusiones con conflictos resueltos, revisadas antes de `main`.
- **Commits:** imperativo con prefijo `feat:`, `fix:`, `docs:`, `chore:`, `test:`.
- **PR:** una persona aprueba el PR de otra (C-03). Verificación obligatoria con
  `./scripts/check.sh` (C-04) antes de aprobar. La excepción del 27-nov fue una
  integración directa autorizada por el propietario del repositorio; quedó
  registrada en el historial de `main` y no debe repetirse.
- **Reversión:** `git revert <merge>` antes que borrar commits publicados.

## 3. Hitos y fechas

| Hito | Fecha | Entregable | Estado actual |
| --- | --- | --- | --- |
| H1 | 25 sep | Planeación y repositorio | ✅ (este documento y `docs/01-alcance.md`) |
| H2 | 16 oct | Navegación, F1 y P1 | 🟡 P1 en implementación |
| H3 | 30 oct | F2 en nube, P2 y P3 | 🟡 P2 en implementación; P3 listo |
| H4 | 12 nov | App U II completa (F1–F7, S1–S8) | 🟡 Brecha documentada en `docs/estado.md` |
| H5 | 27 nov | Reporte de pruebas y builds diagnosticados | 🟡 Pruebas en verde; builds pendientes |
| H6 | 4 dic | Permisos, 3 estados, optativas, manifiesto | 🔄 En curso |
| H7 | 7–11 dic | AAB/APK firmado, distribución y defensa | ⬜ Pendiente |

## 4. Responsables por capacidad

| Integrante | Capacidad / requisito | Evidencia |
| --- | --- | --- |
| Victor Javier Brito Vega | Coordinación, ramas, publicación, accesibilidad | Historial de `dev`, `docs/checklist.md` |
| PanAdir | Sistema visual, interfaz y responsive | `apps/web/css/` (`base.css`, `componentes.css`, `responsive.css`, `ajustes.css`), `apps/mobile/lib/diseno/` |
| Sergio Jhoel Garduño Cruz | Datos, filtros, cálculos y pruebas | `apps/web/tests/`, `docs/05-datos.md` |
| Gael Castañeda Beltrán | SOW, PRD, convenciones y textos | `docs/01-alcance.md`, `docs/02-prd.md` |
| Josué Rosales García | Catálogo, QA manual y reporte | `docs/qa.md`, `docs/reporte-qa.md` |
| José Eduardo Casarrubias Aleman | Integraciones, Firebase, PWA y revisión | PR #26, `apps/web/js/pwa.js`, `docs/evidencias/firebase/` |

La tabla de responsabilidades por **capacidad** (P1, P2, P3, O1, O2, O7, O10) se
mantiene en `docs/permisos.md`; cada integrante debe poder explicar y modificar
en vivo su parte (criterio de la defensa).

## 5. Definition of done

Un cambio se considera terminado solo si:

1. Responde a una historia de usuario del caso (`docs/02-prd.md`).
2. Pasa `./scripts/check.sh` (format, analyze, unitarias, widget, API y web).
3. Tiene prueba nueva o modificada que habría detectado el bug (C-05).
4. No sube secretos ni debilita permisos (C-06).
5. Actualiza `docs/estado.md` y, si aplica, `docs/permisos.md`.
6. Tiene aprobación de otra persona y su PR queda registrado.

## 6. Riesgos y decisiones

- **Dispositivo físico:** P1 y P2 requieren evidencia en teléfono real; el
  emulador no sirve (FAQ del enunciado). Se documenta el protocolo en
  `docs/permisos.md` y se captura en `docs/evidencias/permisos/`.
- **Optativas de 3 puntos:** no se usan; por eso no hace falta aprobación
  extraordinaria del docente. Se eligen O1 (2), O2 (2), O7 (1) y O10 (1) = 6 puntos.
- **Proveedor de precios:** sin credenciales reales, el adaptador HTTP queda
  configurable por `--dart-define` y el catálogo simulado sigue siendo el
  predeterminado para pruebas. No se versiona ninguna llave.
- **Firma:** el keystore y sus contraseñas se guardan fuera del repositorio;
  solo se versiona el procedimiento y el hash del artefacto publicado.
