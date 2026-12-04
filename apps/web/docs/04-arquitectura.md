# Arquitectura de la app web (apps/web/docs/04-arquitectura.md)

La app web es una sola página (`index.html`) sin paso de compilación. El HTML
define la estructura y los contenedores; los módulos de `js/` pintan las vistas
y guardan el estado; el service worker guarda una copia para el modo sin
conexión.

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| AW-01 | Una sola página con vistas que se muestran y ocultan por clase | Varias páginas HTML | Mantener el estado del buscador y los filtros entre vistas sin recargar |
| AW-02 | JavaScript nativo con módulos por responsabilidad | Framework con compilación (React, Vue) | El curso no pide build; un archivo por tema se lee y se revisa mejor |
| AW-03 | Estado en memoria y persistencia en `localStorage` | Solo memoria | Favoritos, alertas y sesión sobreviven a la recarga sin backend todavía |
| AW-04 | Service worker network-first para código/datos y caché de respaldo | Solo caché | La app abre sin red y no sirve versiones viejas cuando hay conexión |

## Diagrama (6 nodos)

```mermaid
flowchart LR
  A["index.html + css/estilos.css"] --> B["js/app.js y módulos de interfaz"]
  B --> C[("js/datos.js · catálogo")]
  B --> D[("localStorage · favoritos, alertas y tokens de Firebase")]
  B --> F["HTTPS: Firebase Auth e imágenes"]
  E["sw.js · caché del shell"] -. sirve copia .-> A
  E -. sirve copia .-> B
```

## Capas

1. **Estructura (`index.html` + `css/estilos.css`).** Contenedores con `id`
   estables (`#grid-productos`, `#lista-favoritos`, `#sheet`, `#panel-filtros`,
   `#auth`). No tiene lógica: solo puntos de montaje y textos accesibles.
2. **Estado y cálculo (`js/util.js`, `js/estado.js`, `js/filtros.js`,
   `js/cuentas.js`).** Funciones puras, sin DOM. Se prueban con `node --test`.
3. **Datos (`js/datos.js`).** Catálogo de ejemplo con el mismo contrato que
   consumirá `apps/api` (montos en centavos, ofertas por tienda).
4. **Interfaz (`js/componentes.js`, `js/producto.js`, `js/navegacion.js`,
   `js/inicio.js`, `js/app.js`).** Reciben datos, generan HTML y conectan los
   eventos. `app.js` conserva el estado de la vista y anima con la Web Animations API.
5. **Persistencia (`localStorage`, clave `cazaofertas.v1`).** Un solo objeto
   con `favoritos`, `alertas` y `usuario`.
6. **Caché (`sw.js` + `js/pwa.js`).** Precarga el shell y responde sin red.

## Flujo de una búsqueda

1. El usuario escribe en `#input-busqueda`.
2. `app.js` actualiza `estado.consulta` y llama a `filtros.buscar`.
3. `estado.js` calcula mejor precio y ahorro por producto.
4. `componentes.js` arma las tarjetas y las inserta en `#grid-productos`.
5. Si no hay coincidencias, se muestra `#vacio-busqueda`.

## Flujo de persistencia

1. Un clic en favorito o la creación de una alerta llama a `cuentas.js`.
2. `app.js` guarda el objeto completo con `persistir()`.
3. Al recargar, `localStorage` se lee una vez y se reconstruyen las vistas.

## Cómo escala

- El catálogo vive en un arreglo; para 500 productos conviene paginar el render
  y filtrar antes de pintar (ya se hace: `filtrar` corre sobre el arreglo).
- El historial se genera por semilla; cuando exista backend se cambia la fuente
  sin tocar la vista, porque la forma del arreglo de 30 puntos no cambia.
- El service worker precarga el shell; las imágenes van network-first para no
  servir fotos viejas.

## Cómo se aísla

- Ningún módulo de cálculo toca el DOM; por eso las pruebas corren en Node.
- `localStorage` se encapsula en `crearAlmacen`, con respaldo si el navegador
  está en modo privado.
- Las integraciones externas se cargan con `preconnect` y tienen respaldo:
  si el CDN falla, la app sigue mostrando datos sin animación.
