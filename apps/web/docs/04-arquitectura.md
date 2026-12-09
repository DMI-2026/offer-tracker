# Arquitectura de la app web (apps/web/docs/04-arquitectura.md)

App de una sola página (`index.html`) sin paso de compilación. Cada archivo
tiene una responsabilidad; `index.html` carga un único módulo ES,
`js/main.mjs`, que importa los demás en orden (C-13).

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
    main.mjs          punto de entrada: importa los módulos en orden (C-13)
    dominio/
      validacion.js   límites y validaciones compartidos con la API (C-12)
      tiendas.js      claves e íconos de tiendas para feed y API
    config.js         configuración pública (Firebase/API)
    datos.js          tiendas conocidas y catálogo de ejemplo (solo pruebas)
    util.js           formato y normalización
    estado.js         derivados de producto (precio, ahorro, historial)
    filtros.js        búsqueda sobre el catálogo
    cuentas.js        guardados, alertas y migración de ids (funciones puras)
    iconos.js         SVG inline
    componentes.js    imágenes y respaldo
    producto.js       trampa de foco de modales
    navegacion.js     cierre con Escape
    ofertas.js        lectura del JSON de ofertas
    api.js            cliente de /api/productos (la portada no lo usa)
    auth.js           sesión por /api/auth/* (o Firebase Auth directo)
    accion.js         página accion.html (enlaces de correo de Firebase)
    nube.js           cliente REST de Firestore (listar, leer, guardar, borrar)
    capacidades.js    foto reducida (≤ 300 000 bytes), ubicación y lector de códigos
    notificaciones.js avisos del navegador (por el service worker)
    pwa.js            registro del service worker y aviso de versión nueva
    app/
      contexto.js     estado, persistencia y utilidades compartidas
      inicio.js       carga de ofertas, búsqueda y tarjetas
      listas.js       guardados, alertas, cuenta y navegación
      ficha.js        detalle de producto
      acceso.js       modal de login/registro
      reporte.js      reportes: ranuras {uid}_N, foto en la nube, sincronizar, borrar, «Ver foto»
      ajustes.js      tarjeta de Cuenta: permisos, «Mis reportes» y privacidad
    app.js            arranque y cableado de eventos
  sw.js               caché, modo sin conexión y clic en los avisos
  datos/              ofertas.json e historial.json (los genera el cron)
```

## Capas

1. **Estructura y estilos.** HTML con `id` estables; CSS dividido por base,
   componentes, responsive y ajustes. Sin lógica en el HTML.
2. **Dominio puro.** `util`, `estado`, `filtros`, `cuentas`, `datos`. No tocan
   el DOM y se prueban con `node --test`.
3. **Servicios.** `ofertas` (JSON real), `api` (Express opcional; la portada
   no lo usa desde #109), `auth` (Firebase/backend), `notificaciones` y `pwa`.
4. **Interfaz.** `app/contexto` comparte estado y helpers; `app/inicio`,
   `app/listas`, `app/ficha` y `app/acceso` montan cada vista; `app.js` solo
   cablea eventos y arranca.
5. **Apoyo visual.** `componentes`, `producto`, `navegacion`, `iconos`.
6. **Persistencia.** `localStorage` para guardados y alertas de la web;
   Firebase Auth para la cuenta, a través de la API (`/api/auth/*`) en la
   web publicada; sin `CAZA_API_URL`, directo.
7. **Caché.** `sw.js` precarga el shell, usa network-first para código/datos y
   deja copia para abrir sin red. Al tocar un aviso de precio enfoca la
   pestaña de la web o abre su alcance (`notificationclick`). Con una versión
   nueva, `pwa.js` muestra «Hay una versión nueva» y solo recarga al tocar
   «Actualizar».

## Flujo de carga y búsqueda

1. Al abrir, `app/inicio.js` muestra «Cargando ofertas…» y descarga
   `datos/ofertas.json` con `ofertas.js`. Si falla, muestra «No pudimos cargar
   las ofertas de hoy» con «Reintentar». Nunca muestra el catálogo de ejemplo.
2. Cada oferta se convierte en producto con id `real-{clave}` (estable).
3. `app/inicio.js` escucha `#input-busqueda`, actualiza `estado.consulta` y
   filtra con `filtros.buscar` sobre las ofertas de hoy. Sin resultados dice
   «Sin resultados en las ofertas de hoy para «…»» con «Limpiar búsqueda».
4. Las tarjetas se insertan en `#grid-productos` de 12 en 12; el scroll
   infinito se detiene en la última oferta (no repite) y oculta `#fin-lista`.

## Flujo de cuenta y datos

1. `app/acceso.js` valida el formulario y llama a `auth.js`.
2. `auth.js` usa el backend (`/api/auth/*`) si `CAZA_API_URL` está configurada;
   si no, Firebase Auth directo.
3. La sesión se guarda como token de Firebase; `contexto.js` la expone a las
   vistas.
4. Guardados y alertas de la web se guardan en `localStorage` (documentado en
   `legal.html`); no se suben a la cuenta. Al cargar, `cuentas.migrarGuardados`
   pasa los ids viejos `real-rN-clave` a `real-clave` y descarta los del
   catálogo de ejemplo.
5. Las alertas se comparan solo con las ofertas de hoy (nunca con la copia
   guardada) mientras la página está abierta; si el precio llega al objetivo,
   `notificaciones.js` muestra el aviso con `registration.showNotification`
   (respaldo: `new Notification` donde exista). Quitar un guardado conserva
   su copia si una alerta la usa, y una alerta cuya oferta ya no está en el
   feed se sigue viendo y se puede borrar.

## Historial de precios

`scripts/actualizar-ofertas.mjs` registra un punto diario por oferta en
`datos/historial.json`, con la clave de la oferta como llave. La ficha muestra
la gráfica solo con 2+ días reales; con un solo día dice «Precio registrado
hoy» (o la fecha) sin prometer más. No se inventan precios. Si la oferta
desaparece del feed, deja de acumular.

## Cómo escala

- El render pagina de 12 en 12; para catálogos grandes se cambia `PAGINA`.
- `js/api.js` ya convierte `/api/productos` al formato de las vistas, pero
  desde D-14 la portada solo lee el JSON publicado con la web.
- El CSS está separado por capas para cambiar un componente sin romper otro.
- Las integraciones externas se pueden desactivar; la app sigue usable.
