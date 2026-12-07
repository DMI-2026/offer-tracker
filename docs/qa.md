# Checklist de QA manual (docs/qa.md)

> **Histórico (2026-12-07).** Esta lista es de la v1 de noviembre, con el
> catálogo de ejemplo, chips de categoría, filtros de precio y tienda, orden
> por ahorro y fichas de 3 ofertas: nada de eso existe ya en la web, que solo
> muestra las ofertas reales de `datos/ofertas.json` (D-14). Para la web
> actual usa [`apps/web/docs/smoke.md`](../apps/web/docs/smoke.md). Se conserva
> como evidencia de la corrida registrada en `docs/reporte-qa.md`.
>
> Recorrido de 20 pasos para validar la app web antes de cada entrega.
> Se ejecuta a mano en el navegador; los hallazgos se registran en `docs/reporte-qa.md`.
>
> Responsable: Josué Rosales García (datos, catálogo y control de calidad).

## Preparación

```bash
cd apps/web
python3 -m http.server 8095      # o: npx serve .
# abrir http://localhost:8095
```

Antes de empezar: consola del navegador abierta (F12 → Console) y caché limpia.
Apunta navegador y versión en el registro del final.

## Los 20 pasos

| # | Paso | Resultado esperado |
| --- | --- | --- |
| 1 | Abrir la app servida en local. | Carga completa y consola sin errores. |
| 2 | Revisar la vista de inicio. | La cuadrícula muestra productos y el conteo de ofertas es visible. |
| 3 | Buscar `audifonos` (sin acento). | Aparece el producto de audio correspondiente. |
| 4 | Buscar `AUDÍFONOS` (con acento y mayúsculas). | Mismos resultados que el paso 3. |
| 5 | Buscar una marca (`lenovo`). | Aparecen solo productos de esa marca. |
| 6 | Buscar una categoría (`tecnologia`). | Aparecen solo productos de esa categoría. |
| 7 | Buscar un texto inexistente (`zzz`). | Se muestra el estado vacío con opción de limpiar filtros. |
| 8 | Pulsar el botón de limpiar búsqueda. | Vuelve el catálogo completo y el campo queda vacío. |
| 9 | Filtrar por categoría con un chip (`Hogar`). | Solo se listan productos de hogar y el chip queda activo. |
| 10 | Filtrar por precio `Bajo`. | Ningún resultado supera los $1,000. |
| 11 | Filtrar por tienda (`Liverpool`). | Solo aparecen productos con oferta en esa tienda. |
| 12 | Combinar categoría + precio + tienda. | Los resultados cumplen las tres condiciones a la vez. |
| 13 | Ordenar por `Precio` y luego por `Ahorro`. | El orden cambia y respeta el criterio elegido. |
| 14 | Abrir la ficha de un producto. | Se ven las 3 ofertas, el mejor precio y el `hace X` de cada tienda. |
| 15 | Revisar las imágenes de las tarjetas. | Cargan o, si fallan, muestran el respaldo con el icono (sin ícono roto). |
| 16 | Guardar un producto en favoritos. | El botón cambia de estado y el producto aparece en la lista de favoritos. |
| 17 | Quitar ese favorito. | Sale de la lista y el botón vuelve a su estado inicial. |
| 18 | Crear una alerta de precio y repetirla. | La primera se guarda; la segunda avisa que ya existe (sin duplicar). |
| 19 | Recargar la página. | Favoritos y alertas siguen ahí (persistencia local). |
| 20 | Iniciar sesión con correo inválido y luego válido; cerrar sesión. | El correo inválido se rechaza con mensaje; el válido entra; al cerrar, las vistas privadas quedan bloqueadas. |

## Registro de la corrida

| Campo | Valor |
| --- | --- |
| Fecha | |
| Navegador y versión | |
| Commit revisado | |
| Pasos en verde | / 20 |
| Hallazgos abiertos | |

Al terminar, actualiza `docs/reporte-qa.md` con los pasos que fallen y su severidad.
