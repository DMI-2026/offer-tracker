(function (App) {
  'use strict';
  var $ = App.$, esc = App.esc, avisar = App.avisar, persistir = App.persistir;
  var animarConteo = App.animarConteo, animarTarjetas = App.animarTarjetas;
  var animarPanelFicha = App.animarPanelFicha, burbujaEn = App.burbujaEn;
  var mostrarImagenesFeed = App.mostrarImagenesFeed, claveTiendaReal = App.claveTiendaReal;
  var ofertaRealAProducto = App.ofertaRealAProducto, productoPorId = App.productoPorId;
  var alternarGuardado = App.alternarGuardado, renderGuardados = App.renderGuardados;
  var enlaceDeProducto = App.enlaceDeProducto, irALaPagina = App.irALaPagina;
  var bloqueHistorial = App.bloqueHistorial, graficaReal = App.graficaReal;
  var fechaCorta = App.fechaCorta, retomarIntencion = App.retomarIntencion;
  var movimientoActivo = App.movimientoActivo;
  var estado = App.estado, Auth = App.Auth, Avisos = App.Avisos;
  var Datos = App.Datos, Util = App.Util, Estado = App.Estado, Cuentas = App.Cuentas;
  var Componentes = App.Componentes, Iconos = App.Iconos, Producto = App.Producto;
  var R = App.runtime, I = App.intencion;
  var W = window, Filtros = App.Filtros, Navegacion = App.Navegacion;
  var Validacion = App.Validacion;

/* ---------- Búsqueda ---------- */

  var inputBusqueda = $('#input-busqueda');
  var btnLimpiar = $('#btn-limpiar');
  var temporizadorBusqueda;

  function aplicarBusqueda() {
    estado.consulta = Validacion.recortar(inputBusqueda.value, Validacion.LIMITES.busquedaMax);
    if (inputBusqueda.value !== estado.consulta) inputBusqueda.value = estado.consulta;
    btnLimpiar.hidden = !estado.consulta;
    renderInicio();
  }

  inputBusqueda.addEventListener('input', function () {
    W.clearTimeout(temporizadorBusqueda);
    temporizadorBusqueda = W.setTimeout(aplicarBusqueda, 140);
  });
  btnLimpiar.addEventListener('click', function () {
    inputBusqueda.value = '';
    estado.consulta = '';
    btnLimpiar.hidden = true;
    inputBusqueda.focus();
    renderInicio();
  });
  $('#btn-limpiar-busqueda').addEventListener('click', function () {
    inputBusqueda.value = '';
    estado.consulta = '';
    btnLimpiar.hidden = true;
    renderInicio();
  });
  $('#btn-reintentar').addEventListener('click', function () {
    return cargarOfertasReales();
  });

  
/* ---------- Tarjetas, ficha y listas ---------- */

  function tarjeta(producto, vistaId) {
    var mejor = Estado.mejor(producto);
    var ahorro = Estado.ahorroPct(producto);
    var fav = Cuentas.esFavorito(estado.favoritos, producto.id);
    var tiendas = Estado.ordenadas(producto).slice(0, 3).map(function (oferta) {
      return '<span title="' + esc(Datos.TIENDAS[oferta.t].nombre) + '" data-icono="' + esc(Datos.TIENDAS[oferta.t].icono) + '"></span>';
    }).join('');
    return (
      '<article class="card">' +
      '<button class="card-abrir" data-producto="' + esc(vistaId) + '" type="button">' +
      '<div class="card-img">' + Componentes.crearImagen(producto.img, '') +
      (ahorro > 0 ? '<span class="descuento">−' + ahorro + '%</span>' : '') +
      '</div><div class="card-cuerpo"><div class="card-nombre">' + esc(producto.nombre) + '</div>' +
      '<div class="card-precio"><strong>' + esc(Util.pesos(mejor.precio)) + '</strong><span>' + esc(Datos.TIENDAS[mejor.t].nombre) + '</span></div>' +
      '<div class="tiendas-mini">' + tiendas + '</div></div></button>' +
      '<button class="card-fav' + (fav ? ' activo' : '') + '" type="button" data-fav="' + esc(producto.id) + '" aria-pressed="' + (fav ? 'true' : 'false') + '" aria-label="Guardar ' + esc(producto.nombre) + '" data-icono="heart"></button>' +
      '</article>'
    );
  }

  /** Agrega la siguiente página sin repetir ofertas; al terminar oculta el indicador. */
  function pintarPagina() {
    var inicio = R.paginaCargada * R.PAGINA;
    var fin = Math.min(inicio + R.PAGINA, R.listaBase.length);
    var nodos = [];
    for (var i = inicio; i < fin; i++) {
      var producto = R.listaBase[i];
      R.mapaVista[producto.id] = producto;
      nodos.push(tarjeta(producto, producto.id));
    }
    if (nodos.length) {
      var grid = $('#grid-productos');
      grid.insertAdjacentHTML('beforeend', nodos.join(''));
      var nuevas = Array.prototype.slice.call(grid.children, -nodos.length);
      Componentes.engancharImagenes(grid);
      Iconos.pintar(grid);
      animarTarjetas(nuevas);
      R.paginaCargada += 1;
    }
    var hayMas = fin < R.listaBase.length;
    $('#fin-lista').style.display = hayMas ? '' : 'none';
    if (!hayMas && R.observadorFin) R.observadorFin.disconnect();
  }

  function cargarMas() {
    if (R.paginaCargada * R.PAGINA >= R.listaBase.length) return;
    pintarPagina();
  }

  function observarFin() {
    var fin = $('#fin-lista');
    if (!fin) return;
    if (!W.IntersectionObserver) return;
    if (!R.observadorFin) {
      R.observadorFin = new W.IntersectionObserver(function (entradas) {
        if (entradas[0] && entradas[0].isIntersecting) cargarMas();
      }, { rootMargin: '700px 0px' });
    }
    R.observadorFin.disconnect();
    if (R.paginaCargada * R.PAGINA < R.listaBase.length) R.observadorFin.observe(fin);
  }

  /** Cargando, error con «Reintentar» o nada cuando ya hay ofertas. */
  function pintarEstadoFeed() {
    var caja = $('#estado-feed');
    var texto = $('#estado-feed-texto');
    var reintentar = $('#btn-reintentar');
    if (R.estadoFeed === 'cargando') {
      texto.textContent = 'Cargando ofertas…';
      reintentar.hidden = true;
      caja.hidden = false;
    } else if (R.estadoFeed === 'error') {
      texto.textContent = 'No pudimos cargar las ofertas de hoy. Revisa tu conexión e inténtalo de nuevo.';
      reintentar.hidden = false;
      caja.hidden = false;
    } else {
      caja.hidden = true;
    }
  }

  function pintarVacio() {
    var vacio = $('#vacio-busqueda');
    vacio.hidden = R.estadoFeed !== 'listo' || R.listaBase.length > 0;
    if (vacio.hidden) return;
    $('#vacio-busqueda-texto').textContent = estado.consulta
      ? 'Sin resultados en las ofertas de hoy para «' + estado.consulta + '».'
      : 'Hoy no hay ofertas publicadas. Vuelve más tarde.';
    $('#btn-limpiar-busqueda').hidden = !estado.consulta;
  }

  function renderInicio() {
    // Solo ofertas reales de datos/ofertas.json; nunca el catálogo de ejemplo.
    R.catalogoActivo = R.productosReales;
    var etiquetas = { cargando: 'cargando…', error: 'sin datos', listo: R.fuenteDatos };
    $('#fuente-datos').textContent = etiquetas[R.estadoFeed] || '';
    R.listaBase = R.estadoFeed === 'listo'
      ? Filtros.buscar(R.catalogoActivo, {
          consulta: estado.consulta,
          categoria: 'Todas',
          precio: 'todos',
          tiendas: [],
          orden: 'precio',
        })
      : [];
    animarConteo($('#conteo-ofertas'), R.listaBase.length);
    $('#grid-productos').innerHTML = '';
    R.mapaVista = {};
    R.paginaCargada = 0;
    pintarEstadoFeed();
    pintarVacio();
    $('#fin-lista').style.display = 'none';
    if (R.listaBase.length) pintarPagina();
    observarFin();
  }

  /** Descarga datos/ofertas.json; si falla, muestra el error con «Reintentar». */
  async function cargarOfertasReales() {
    var modulo = W.CazaOfertas;
    R.estadoFeed = 'cargando';
    renderInicio();
    var datos = modulo ? await modulo.cargar() : null;
    if (!datos) {
      R.estadoFeed = 'error';
      renderInicio();
      return;
    }
    R.reales = datos;
    R.productosReales = datos.ofertas.map(ofertaRealAProducto);
    R.fuenteDatos = 'ofertas de hoy';
    // Los guardados que siguen en el feed se actualizan con el precio de hoy.
    R.productosReales.forEach(function (producto) {
      if (Object.prototype.hasOwnProperty.call(estado.snapshots, producto.id)) {
        estado.snapshots[producto.id] = producto;
      }
    });
    persistir();
    try {
      var series = await modulo.cargarHistorial();
      if (series) R.historialReal = series;
    } catch (error) {}
    R.estadoFeed = 'listo';
    renderInicio();
    App.renderTodo();
  }

  App.renderInicio = renderInicio;
  App.cargarOfertasReales = cargarOfertasReales;
  App.tarjeta = tarjeta;
})(window.CazaApp);
