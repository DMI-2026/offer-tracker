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
