# Fuentes y licencias (docs/fuentes.md)

> Origen de los datos de ejemplo y de los recursos visuales de Cazaofertas.
>
> Responsable: Josué Rosales García (datos, catálogo y control de calidad).

## 1. Precios y ofertas

| Aspecto | Detalle |
| --- | --- |
| Origen | **Datos ficticios** creados para el prototipo. No son cotizaciones reales. |
| Formato | Entero en centavos (`precio`, `envio`) con moneda MXN. `129900` = $1,299.00. |
| Vigencia | El campo `hace` indica minutos desde la última consulta simulada. |
| Uso | Solo demostración y pruebas automatizadas. **No usar para decisiones de compra.** |

Ningún precio proviene de un raspado de sitios de comercio ni de una API de terceros.

## 2. Tiendas

Los nombres (Amazon, Liverpool, Mercado Libre, Walmart, Coppel, Sears) se citan como referencia
del mercado mexicano. No existe afiliación, patrocinio ni uso de logotipos de esas marcas; en la
interfaz solo se muestran nombres y un icono genérico propio.

## 3. Imágenes

| Aspecto | Detalle |
| --- | --- |
| Fuente prevista | [Unsplash](https://unsplash.com) |
| Licencia | [Unsplash License](https://unsplash.com/license): uso comercial y no comercial gratuito, sin permiso previo; no se puede revender la foto sin modificarla ni recompilar un servicio similar a Unsplash. |
| Formato de URL | `https://images.unsplash.com/photo-<id>?auto=format&fit=crop&w=700&q=80` |
| Atribución | Recomendada (fotógrafo y Unsplash), aunque la licencia no la exige. |
| Verificación | Al dar de alta una URL: debe responder **HTTP 200** y mostrar la foto esperada. |

La portada del formulario de acceso (`#auth-art-img` en `index.html`) ya usa una foto de Unsplash
bajo esa licencia.

## 4. Iconos y tipografías

- **Iconos:** set SVG propio de trazo (24 × 24, `stroke`), sin dependencias externas ni licencias
  de terceros.
- **Tipografías:** el CSS declara `Space Grotesk` y `Archivo` con respaldo del sistema
  (`-apple-system`, `Segoe UI`, `Roboto`). Si se cargan desde Google Fonts, su licencia es
  **SIL Open Font License 1.1**, que permite uso comercial y autoconsumo.

## 5. Historial de precios

El historial de 30 días (`js/estado.js`) se **genera de forma determinista** a partir del precio
mínimo de cada producto. No representa una serie histórica real.

## 6. Cómo dar de alta una fuente nueva

1. Confirmar que la licencia permite uso comercial y redistribución en un proyecto escolar.
2. Preferir URLs estables y con respaldo local si el recurso es crítico.
3. Verificar que responda `HTTP 200` antes de commitear.
4. Anotar aquí el origen, la licencia y la fecha de alta.

| Fecha | Recurso | Origen | Licencia | Verificado |
| --- | --- | --- | --- | --- |
| 2026-11-14 | Catálogo de ejemplo (6 productos) | Elaboración propia | Uso interno del proyecto | Sí |
| 2026-11-14 | Foto de portada del acceso | Unsplash | Unsplash License | Sí |
