# Integración continua y protección de ramas

> Cierra el pendiente de la issue **#50**: el gate de pruebas ya no depende del
> hook local ni de `--no-verify`.

## 1. Qué corre en cada PR

`.github/workflows/ci.yml` se dispara en **cada pull request hacia `dev` y
`main`** y ejecuta lo mismo que `scripts/check.sh`:

| Paso | Comando | Qué cubre |
| --- | --- | --- |
| Flutter · formato | `dart format --set-exit-if-changed lib test` | estilo |
| Flutter · análisis | `flutter analyze` | errores y lints |
| Flutter · pruebas | `flutter test` | 294 pruebas (unitarias, widget, integración) |
| API · pruebas | `npm ci && node --test` | endpoints y validación |
| Web · sintaxis y pruebas | `node --check` + `node --test` | JS de la web |

Todas las acciones están fijadas por **SHA** con el tag en un comentario, y el
workflow corre con `permissions: contents: read`.

## 2. Lo que falta activar (2 minutos, dueño del repo)

GitHub no permite configurar la protección de rama desde el repositorio, se hace
en la interfaz:

1. **Settings → Rules → Rulesets → New ruleset → New branch ruleset**.
2. Nombre: `proteger dev y main`.
3. *Target branches*: **Add target → Include by pattern** → `dev` y `main`.
4. Marca **Require status checks to pass** y elige el check **`check`** del
   workflow CI.
5. Marca **Require a pull request before merging** (1 aprobación) y **Block force
   pushes**.
6. **Create**.

Con eso, un PR con pruebas rotas ya no se puede integrar y el hook local queda
solo como comodidad.

## 3. Hook local (opcional)

```bash
git config core.hooksPath .githooks
```

El hook `.githooks/pre-commit` ejecuta `./scripts/check.sh`. No hay copia
duplicada en `scripts/pre-commit`.
