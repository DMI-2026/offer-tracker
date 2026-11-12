# Equipo y calendario (docs/00-equipo.md)

## Roles

| Persona | Rol | Archivos que posee | Aprueba PR de |
| --- | --- | --- | --- |
| Victor Javier Brito Vega | Líder y coordinación del repositorio | Base, documentación de proceso, accesibilidad y publicación | Sergio, PanAdir, Gael, Josué y José Eduardo |
| PanAdir | Interfaz y experiencia móvil | `apps/web/css/`, componentes y microinteracciones | Victor y Gael |
| Sergio Jhoel Garduño Cruz | Lógica, datos y pruebas | `apps/web/js/`, `apps/api/` y pruebas | Victor y José Eduardo |
| Gael Castañeda Beltrán | Documentación y contenido | Documentos 01, 02, 06 y textos visibles | Victor y PanAdir |
| Josué Rosales García | Catálogo y control de calidad | `apps/web/js/datos.js`, documento 05 y QA | Sergio y José Eduardo |
| José Eduardo Casarrubias Aleman | Integraciones, rendimiento y revisión | PWA, documentos 03 y 04, revisión de PR | Victor y Sergio |

Regla de autoría: cada commit sale con la cuenta de GitHub de su autor. Una
persona no puede aprobar su propio PR; la coordinación (Victor) fusiona a `dev`.

## Bloques de trabajo por semana

| Semana | Foco | Entregables | Responsable principal |
| --- | --- | --- | --- |
| 1 | Base del repositorio y documentación | `AGENTS.md`, README, plantillas, verificación y PWA base | Victor |
| 2 | Interfaz y sistema visual | CSS, componentes, responsive y microinteracciones | PanAdir |
| 3 | Lógica, filtros y pruebas | Modelo de datos, búsqueda, filtros y `node --test` | Sergio |
| 4 | Catálogo y QA | Productos, imágenes verificadas y pruebas de datos | Josué |
| 5 | Documentación y textos | SOW, PRD, convenciones y cadenas visibles | Gael |
| 6 | Integraciones y cierre | PWA, accesibilidad, rendimiento y revisión final | José Eduardo |

Cada semana cierra con un PR aprobado por otra persona y fusionado a `dev`.
