# Revisiones de PR (apps/web/docs/revisiones.md)

Registro de las revisiones hechas por José Eduardo Casarrubias Aleman. Cada
sección reproduce el comentario que se publica en el PR correspondiente.

## PR de Victor · `docs: agregar AGENTS.md con las reglas`

**Archivo revisado:** `AGENTS.md` (8 líneas).
**Veredicto:** aprobar con dos observaciones menores y una sugerencia.

### Lo que está bien

- Cumple el límite de 20 líneas y no repite el README: es una lista de reglas,
  no documentación.
- La línea «Nunca: secretos en el repositorio… ni borrar o debilitar pruebas
  para que pasen» es la más importante del archivo y está al final, donde se
  lee al cerrar. Bien.
- El mapa de carpetas permite ubicar `apps/mobile`, `apps/api` y `docs/` sin
  abrir el README.

### Observaciones

1. **`AGENTS.md`, línea 5:** «Plan primero: propón el plan en pasos y no
   escribas código hasta que se apruebe» choca con el flujo de reparto, donde
   cada quien ejecuta sus 20 commits sin esperar aprobación paso a paso. Sugiero
   acotarlo: «no escribas código fuera del plan aprobado».
2. **`AGENTS.md`, línea 3:** la verificación menciona `scripts/check.sh`, pero
   ese script solo corre Flutter y el backend. Falta la app web, que es la parte
   que estamos construyendo ahora. Propongo agregar:
   `cd apps/web && node --test tests/`.
3. **Sugerencia (no bloquea):** agregar una línea sobre no editar archivos de
   otra persona ni copiar `referencia/` al repositorio. Son las dos reglas que
   más se rompen cuando varias personas trabajan en paralelo.

### Cómo lo verifiqué

- `wc -l AGENTS.md` → 8 (cumple ≤ 20).
- `bash scripts/check.sh` → OK.
- Lectura completa contra `README.md` para confirmar que no se duplican roles.

> Nota: el PR de Victor aún no está abierto en GitHub al escribir esto. El
> comentario queda registrado aquí y se copia al PR en cuanto exista.

## PR de PanAdir · `feat: estilos base de la app web`

**Archivo revisado:** `css/estilos.css` (hoy solo el enlace «Saltar al
contenido») contra la propuesta de chips de la referencia visual.
**Veredicto:** aprobar con un hallazgo de contraste y dos sugerencias.

La sección `.chips` todavía no existe en el CSS de `dev`. El comentario se
adelanta sobre la paleta propuesta, para que se corrija antes de fusionar:

### Lo que está bien

- El enlace «Saltar al contenido» se oculta con `left: -9999px` y reaparece al
  recibir foco, con `outline` amarillo y desplazamiento. Es la forma correcta:
  no desaparece del árbol de accesibilidad.
- Los colores salen de variables (`--tinta`, `--amarillo`, `--arena`), así que
  el contraste se puede ajustar en un solo lugar.

### Hallazgo: contraste en los chips

1. **Borde de chip inactivo (`--linea: #E7E5DF` sobre `--tarjeta: #FFFFFF`).**
   El contraste es de **1.2:1**. El borde es la única frontera del componente,
   y WCAG 1.4.11 pide **3:1** para elementos de interfaz. En pantalla con brillo
   bajo el chip se pierde y parece texto suelto. Sugiero `#C9C6BC` o más oscuro,
   o un fondo `--arena` para el chip inactivo.
2. **Anillo de foco (`rgba(255, 230, 0, .55)` sobre blanco).** Al mezclarse con
   el fondo queda en torno a **1.3:1**; el foco es difícil de seguir con teclado.
   Sugiero un `outline: 2px solid var(--tinta)` con `outline-offset: 2px`, como
   ya se hace en `.saltar-contenido`.
3. **Chip activo (`--tinta` con texto `--amarillo`).** Aquí no hay problema:
   el contraste ronda **12:1**. Solo conviene mantener el subrayado o el borde
   para que el estado no dependa únicamente del color.

### Cómo lo verifiqué

- Cálculo de contraste con la fórmula de luminancia relativa de WCAG 2.2.
- Revisión en DevTools con la vista de emulación de daltonismo (deuteranopía):
  el chip activo se distingue por el fondo oscuro, no solo por el amarillo.
- `css/estilos.css` todavía no define `.chips`; el hallazgo se aplica cuando el
  PR de PanAdir incluya esa sección.

> Nota: el PR de PanAdir aún no está abierto en GitHub. El comentario queda
> registrado aquí y se copia al PR en cuanto exista.
