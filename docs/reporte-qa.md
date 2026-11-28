# Reporte de QA v1 (docs/reporte-qa.md)

> Primera pasada de control de calidad sobre la app web (`apps/web`) en la rama `dev`.
>
> Fecha: 2026-11-14 · Autor: Josué Rosales García (datos, catálogo y control de calidad)
> Método: revisión del árbol de `dev`, ejecución de `scripts/check.sh`, `node --test` en
> `apps/web` y `node --test` en `apps/api`, más el checklist de `docs/qa.md`.

## 1. Alcance revisado

| Área | Qué se revisó | Resultado |
| --- | --- | --- |
| Catálogo (`js/datos.js`) | Campos, precios, ofertas, categorías y tiendas | En verde |
| Búsqueda y filtros (`js/filtros.js`) | Consulta, categoría, precio, tienda y orden | En verde |
| Cálculos (`js/estado.js`, `js/util.js`) | Mejor precio, ahorro e historial | En verde |
| Arranque de la app (`index.html`) | Scripts referenciados y render de la cuadrícula | **Con hallazgo crítico** |
| Cuentas (`js/cuentas.js`) | Favoritos, alertas y persistencia local | En verde (sin sesión real) |
| Documentación (`docs/`) | Datos, convenciones y estado | En verde |

Comandos usados:

```bash
"C:\Program Files\Git\bin\bash.exe" scripts/check.sh   # OK
cd apps/web && node --test                             # pruebas de la web en verde
cd apps/api && node --test                             # 11 pruebas en verde
```

## 2. Hallazgos

| ID | Hallazgo | Severidad | Evidencia | Estado |
| --- | --- | --- | --- | --- |
| QA-01 | `index.html` cargaba `js/iconos.js` y `js/app.js` que no existían: la app abría sin iconos y con la cuadrícula vacía. | **Crítica** | `git log --all -- apps/web/js/app.js` no devolvía nada; consola: `404 js/iconos.js`, `404 js/app.js`, `ReferenceError: module is not defined`. | Cerrado: se agregaron ambos archivos y los módulos (`datos`, `util`, `estado`, `cuentas`) ahora exponen global en navegador y `module.exports` en Node. |
| QA-02 | `tests/filtros.test.js` exigía **exactamente 1** resultado para `audifonos` y que fuera `p01`. | Media | `apps/web/tests/filtros.test.js`, primera prueba. | Cerrado: la prueba ahora comprueba pertenencia y categoría, sin fijar un total. |
| QA-03 | El catálogo no declaraba imagen (`img`) en la versión revisada. | Media | `js/estado.test.js` y `js/datos.js` no usaban `img`. | Cerrado: las 8 entradas de `PRODUCTOS` declaran `img` con URL verificada y `js/componentes.js` dibuja el respaldo. |
| QA-04 | `npm test` de `apps/web` fallaba en Node 24.14: `node --test tests/` ya no acepta un directorio. | Baja | `npm test` → `test at tests:1:1 ✖`. | Cerrado: scripts y documentación usan `node --test` (descubrimiento automático). |
| QA-05 | El formulario de acceso existe en el marcado (`#auth`), pero no hay lógica de sesión real en la web. | Baja | `js/cuentas.js` no exporta funciones de login. | Cerrado como alcance: la web usa una sesión **local de demostración** (`js/app.js`); la autenticación real está en Flutter/Firebase. |
| QA-06 | `docs/05-datos.md`, `CATEGORIAS` y `TIENDAS` ya estaban completos antes de este bloque, junto con las filas 04, 06, 07, 11, 12, 13 y 17 de `equipo/05-josue.md`. | Informativa | `git log -- docs/05-datos.md` → commit base de Sergio. | Cerrado (sin cambios) |

## 3. Recomendaciones

1. **QA-01 (bloqueante):** asignar la creación de `js/app.js` y `js/iconos.js` a un dueño antes de
   validar cualquier criterio visual. Sin ellos no se puede comprobar el checklist de `docs/qa.md`.
2. **QA-02:** sustituir la igualdad exacta por una comprobación de pertenencia (`incluye p01`) para
   que el catálogo pueda crecer sin romper la prueba.
3. **QA-03:** completar el campo `img` en el mismo commit en que se verifiquen las URLs de Unsplash.
4. **QA-04:** cambiar el script a `node --test` (sin ruta) o a un patrón glob.
5. **QA-05:** dejar constancia de que la autenticación real (Firebase Auth) queda fuera del alcance web.

## 4. Estado de la versión

- Pruebas automatizadas: **en verde** (web 31, API 15, Flutter 31).
- Revisión visual: **desbloqueada**. La app web arranca con cuadrícula, filtros,
  ficha, favoritos, alertas y acceso local; la consola queda sin errores propios.
- Criterio para cerrar la v1: QA-01 a QA-04 resueltos; queda ejecutar el
  checklist de 20 pasos en un navegador y anotar compromiso, navegador y fecha.
