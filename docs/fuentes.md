# Fuentes y licencias (docs/fuentes.md)

> Origen de los datos de ejemplo y de los recursos visuales de Cazaofertas.
>
> Responsable: Josué Rosales García (datos, catálogo y control de calidad).

## 1. Precios y ofertas

| Aspecto | Detalle |
| --- | --- |
| Origen | **Ofertas reales** del RSS público de Promodescuentos. El catálogo de ejemplo de `js/datos.js` ya no se muestra en la web (#109, D-13); solo lo usan las pruebas. |
| Formato | Entero en centavos (`precio`, `envio`) con moneda MXN. `129900` = $1,299.00. |
| Vigencia | `hace` sale de la fecha de cada oferta en el feed (si la fecha es inválida queda vacía). `actualizadoEn` lo pone el script cuando las ofertas cambian; si son las mismas, no se reescribe el archivo (#45). Los precios pueden cambiar sin aviso. |
| Uso | Demostración informativa. Verifica el precio final en la publicación original. |

El feed se lee cada 30 minutos con un User-Agent que identifica al proyecto. No se raspan
páginas de tiendas ni se usan APIs privadas.

## 2. Tiendas

Los nombres (Amazon, Liverpool, Mercado Libre, Walmart, Coppel, Sears) se citan como referencia
del mercado mexicano. No existe afiliación, patrocinio ni uso de logotipos de esas marcas; en la
interfaz solo se muestran nombres y un icono genérico propio.

## 3. Imágenes

| Aspecto | Detalle |
| --- | --- |
| Fuente | [Unsplash](https://unsplash.com) para el catálogo de ejemplo; miniaturas del feed vía el proxy público `images.weserv.nl` (tercero; lo declara `legal.html`). |
| Licencia | [Unsplash License](https://unsplash.com/license): uso comercial y no comercial gratuito, sin permiso previo; no se puede revender la foto sin modificarla ni recompilar un servicio similar a Unsplash. |
| Formato de URL | `https://images.unsplash.com/photo-<id>?auto=format&fit=crop&w=700&q=80` |
| Atribución | Recomendada (fotógrafo y Unsplash), aunque la licencia no la exige. |
| Verificación | Al dar de alta una URL: debe responder **HTTP 200** y mostrar la foto esperada. |

La portada del formulario de acceso (`#auth-art-img` en `index.html`) ya usa una foto de Unsplash
bajo esa licencia.

## 4. Iconos y tipografías

- **Iconos:** set SVG propio de trazo (24 × 24, `stroke`), sin dependencias externas ni licencias
  de terceros.
- **Tipografías:** `DM Sans` y `Outfit` se sirven localmente desde `apps/web/fonts/` con
  **SIL Open Font License 1.1**; no se cargan desde Google Fonts.

## 5. Historial de precios

El historial real se registra un punto por día por oferta en `apps/web/datos/historial.json`
mediante `scripts/actualizar-ofertas.mjs`. La web solo dibuja la gráfica cuando hay 2+ días
registrados; no inventa precios.

## 6. Cómo dar de alta una fuente nueva

1. Confirmar que la licencia permite uso comercial y redistribución en un proyecto escolar.
2. Preferir URLs estables y con respaldo local si el recurso es crítico.
3. Verificar que responda `HTTP 200` antes de commitear.
4. Anotar aquí el origen, la licencia y la fecha de alta.

| Fecha | Recurso | Origen | Licencia | Verificado |
| --- | --- | --- | --- | --- |
| 2026-11-14 | Catálogo de ejemplo (6 productos) | Elaboración propia | Uso interno del proyecto | Sí |
| 2026-11-14 | Foto de portada del acceso | Unsplash | Unsplash License | Sí |
