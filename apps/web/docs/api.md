# Contrato de datos · apps/web

Mismo contrato que expondrá `apps/api` en la semana 10. Todos los montos van en **centavos enteros** (M-01).

## Producto

| Campo | Tipo | Notas |
| --- | --- | --- |
| `id` | string | `p01`, `p02`… |
| `nombre` | string | Texto visible |
| `marca` | string | Texto visible |
| `categoria` | string | Una de `CATEGORIAS` |
| `desc` | string | Una o dos frases |
| `ofertas` | Oferta[] | Mínimo 3 por producto |

## Oferta

| Campo | Tipo | Notas |
| --- | --- | --- |
| `t` | string | Clave de tienda (`amazon`, `liverpool`, `mercado`…) |
| `precio` | int | Centavos, mayor que 0 |
| `envio` | int | Centavos; 0 = envío gratis |
| `hace` | int | Minutos desde la última actualización |

## Reglas

1. `precioMin` = menor `precio` entre las ofertas del producto.
2. `ahorroPct` = `(max - min) / max` redondeado.
3. El historial tiene 30 puntos y el último **siempre** es `precioMin`.
4. Ninguna oferta se repite por tienda dentro del mismo producto.

## Ejemplos

`mock/productos.json` y `mock/historial.json` son la referencia ejecutable de este contrato.
