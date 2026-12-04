# Arquitectura de la app web (apps/web/docs/04-arquitectura.md)

App de una sola página (`index.html`) sin paso de compilación. Cada archivo
tiene una responsabilidad y los módulos de la interfaz se cargan en orden.

## Estructura

```text
apps/web/
  index.html          vista y puntos de montaje
  legal.html          aviso legal y privacidad
  css/
    fuentes.css       @font-face local
    base.css          reset, variables, topbar, botones y layout
    componentes.css   tarjetas, ficha, listas, perfil y tabbar
    responsive.css    media queries
    ajustes.css       temas visuales y utilidades finales
  js/
    config.js         configuración pública (Firebase/API)
    datos.js          catálogo de ejemplo
    util.js           formato y normalización
    estado.js         derivados de producto (precio, ahorro, historial)
    filtros.js        búsqueda sobre el catálogo
    cuentas.js        favoritos y alertas (funciones puras)
    iconos.js         SVG inline
    componentes.js    imágenes y respaldo
    producto.js       trampa de foco de modales
    navegacion.js     cierre con Escape
    ofertas.js        lectura del JSON de ofertas
    api.js            cliente HTTP opcional
    auth.js           Firebase Auth / backend
    notificaciones.js avisos del navegador
    pwa.js            registro del service worker
    app/
      contexto.js     estado, persistencia y utilidades compartidas
      inicio.js       búsqueda, tarjetas e historial
      listas.js       favoritos, alertas, perfil y navegación
      ficha.js        detalle de producto
      acceso.js       modal de login/registro
    app.js            arranque y cableado de eventos
  sw.js               caché y modo sin conexión
```

## Capas

1. **Estructura y estilos.** HTML con `id` estables; CSS dividido por base,
   componentes, responsive y ajustes. Sin lógica en el HTML.
2. **Dominio puro.** `util`, `estado`, `filtros`, `cuentas`, `datos`. No tocan
   el DOM y se prueban con `node --test`.
3. **Servicios.** `ofertas` (JSON real), `api` (Express opcional), `auth`
   (Firebase/backend), `notificaciones` y `pwa`.
4. **Interfaz.** `app/contexto` comparte estado y helpers; `app/inicio`,
   `app/listas`, `app/ficha` y `app/acceso` montan cada vista; `app.js` solo
   cablea eventos y arranca.
5. **Apoyo visual.** `componentes`, `producto`, `navegacion`, `iconos`.
6. **Persistencia.** `localStorage` para guardados y alertas de la web;
   Firebase Auth para la cuenta. El backend Express es opcional.
7. **Caché.** `sw.js` precarga el shell, usa network-first para código/datos y
   deja copia para abrir sin red.

## Flujo de búsqueda

1. `app/inicio.js` escucha `#input-busqueda`.
2. Actualiza `estado.consulta` y llama a `filtros.buscar`.
3. `estado.js` calcula mejor precio y ahorro.
4. `componentes.js` arma tarjetas y las inserta en `#grid-productos`.
5. El scroll infinito agrega páginas cuando se llega al final.

## Flujo de cuenta y datos

1. `app/acceso.js` valida el formulario y llama a `auth.js`.
2. `auth.js` usa el backend (`/api/auth/*`) si `CAZA_API_URL` está configurada;
   si no, Firebase Auth directo.
3. La sesión se guarda como token de Firebase; `contexto.js` la expone a las
   vistas.
4. Guardados y alertas de la web se guardan en `localStorage` (documentado en
   `legal.html`); los avisos del navegador se disparan al alcanzar el objetivo.

## Historial de precios

`scripts/actualizar-ofertas.mjs` registra un punto diario por oferta en
`datos/historial.json`. La ficha muestra la gráfica solo con 2+ días reales; no
se inventan precios. Si la oferta desaparece del feed, deja de acumular.

## Cómo escala

- El render pagina de 12 en 12; para catálogos grandes se cambia `PAGINA`.
- La API puede sustituir el JSON local sin tocar las vistas.
- El CSS está separado por capas para cambiar un componente sin romper otro.
- Las integraciones externas se pueden desactivar; la app sigue usable.
