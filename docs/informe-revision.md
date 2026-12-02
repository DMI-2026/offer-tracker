# Informe de revisión (apps/web/docs/informe-revision.md)

Revisión de los PR fusionados a `dev` hasta el 12 de noviembre de 2026, con los
hallazgos que quedan abiertos. No se revisa código que todavía no tiene PR.

| PR | Título | Autor | Archivos | Veredicto |
| --- | --- | --- | --- | --- |
| #10 | Victor/20 changelog inicial | VictorBrito13 | 17 (+326/−23) | Aprobado con hallazgos |
| #8 | feat: rediseña la experiencia visual de la app móvil | LaloAleman18 | 9 (+1343/−139) | Aprobado |
| #6 | feat: pantalla de ajustes y notificaciones locales (P3) | LaloAleman18 | 15 (+1377/−8) | Aprobado con pendiente |
| #4 | docs: estado del proyecto y brechas contra el enunciado | LaloAleman18 | 1 (+173) | Aprobado |

## PR #10 · shell web y documentación

**Lo que está bien**

- `index.html` es semántico y corto (67 líneas): `main#app`, cuatro vistas con
  `hidden`, navegación inferior y enlace «Saltar al contenido».
- `css/estilos.css` define el foco visible de `.saltar-contenido`, un detalle de
  accesibilidad que suele olvidarse.
- `manifest.json` declara `lang`, `scope`, `display` y `theme_color`; la
  estructura es correcta.
- Las plantillas de issue/PR y `docs/checklist.md` ordenan el trabajo del equipo.

**Hallazgos**

1. **`index.html`, línea 66: carga `js/app.js`, que no existe en `dev`.** El
   navegador responde 404 y la página queda vacía (el `grid-productos` nunca se
   pinta). También falta `js/iconos.js`, que el HTML usa en `data-icono`. Los
   módulos de cálculo (`util`, `estado`, `filtros`, `cuentas`) están, pero no
   hay quien los consuma.
2. **`css/estilos.css` solo tiene el bloque `.saltar-contenido` (17 líneas).**
   No hay layout, tipografía ni estados; la app se ve como HTML sin estilos.
3. **`manifest.json` declara un único icono SVG.** Chrome en Android acepta SVG,
   pero iOS y varios lanzadores piden PNG de 192 y 512; sin ellos la
   instalación queda a medias.
4. **No hay registro del service worker.** El manifiesto es instalable, pero sin
   `sw.js` la app no abre sin conexión.

**Conclusión:** el PR es correcto como estructura y documentación, pero no
deja una app funcional. Los cuatro hallazgos se cubren con las ramas de
integración de la app web (manifest completo, service worker, módulos de
interfaz y CSS), que deben fusionarse antes de la demo.

## PR #8 · rediseño de la app móvil

**Lo que está bien**

- Navegación inferior con cinco secciones y un tema centralizado
  (`lib/diseno/tema_app.dart`); ya no hay estilos sueltos por pantalla.
- Estados de búsqueda separados: carga, vacío, error y resultados.
- Se conserva la búsqueda real contra Express y el reintento; el rediseño no
  cambió el contrato con la API.

**Hallazgo**

- La evidencia es de emulador (Pixel 8a, Android 15). Falta la corrida en
  teléfono físico, sobre todo para confirmar el teclado y el área segura.

## PR #6 · ajustes y notificaciones locales

**Lo que está bien**

- Recordatorio diario a las 9:00 con zona horaria del dispositivo y
  programación inexacta: no pide el permiso de alarmas exactas.
- Los tres estados del permiso (concedido, denegado y denegado para siempre)
  están cubiertos y el interruptor persiste.
- 20 pruebas en total y `docs/permisos.md` con la fila P3.

**Hallazgo**

- Sigue pendiente la evidencia en teléfono físico de los tres estados. Es el
  único criterio de P3 sin captura.

## PR #4 · estado del proyecto

**Lo que está bien**

- La matriz F1–F7, S1–S8 y P1–P3 y las 14 historias priorizadas coinciden con
  `docs/01-alcance.md` y `docs/02-prd.md`.
- Separa lo hecho de lo que falta por evidencia (H4–H7), sin inflar el avance.

**Hallazgo**

- El documento no menciona la app web, que ya tiene shell y manifiesto. Al
  cerrar la integración conviene agregar una fila para no dejarla fuera del
  estado.

## Pendientes que no son de estos PR

- Los PR de la app web (service worker, manifest, foco, Escape, documentos)
  están en ramas `integracion/*` esperando revisión.
- Las revisiones de los PR de Victor y PanAdir quedan registradas en
  `revisiones.md`; el comentario en GitHub se publica cuando el PR exista.
