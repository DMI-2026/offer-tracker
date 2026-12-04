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
  var MAX_PAGINAS = 12;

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
  $('#btn-reset-filtros').addEventListener('click', function () {
    inputBusqueda.value = '';
    estado.consulta = '';
    btnLimpiar.hidden = true;
    renderInicio();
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
      '<button class="card-abrir" data-producto="' + esc(vistaId) + '" type="button" aria-label="Ver ' + esc(producto.nombre) + '">' +
      '<div class="card-img">' + Componentes.crearImagen(producto.img, producto.nombre) +
      (ahorro > 0 ? '<span class="descuento">−' + ahorro + '%</span>' : '') +
      '</div><div class="card-cuerpo"><div class="card-nombre">' + esc(producto.nombre) + '</div>' +
      '<div class="card-precio"><strong>' + esc(Util.pesos(mejor.precio)) + '</strong><span>' + esc(Datos.TIENDAS[mejor.t].nombre) + '</span></div>' +
      '<div class="tiendas-mini">' + tiendas + '</div></div></button>' +
      '<button class="card-fav' + (fav ? ' activo' : '') + '" type="button" data-fav="' + esc(producto.id) + '" aria-label="' + (fav ? 'Quitar de guardados' : 'Guardar producto') + '" data-icono="heart"></button>' +
      '</article>'
    );
  }

  /** Agrega la siguiente página; se detiene tras un tope para no crecer sin fin. */
  function pintarPagina() {
    if (!R.listaBase.length || R.paginaCargada >= MAX_PAGINAS) {
      $('#fin-lista').style.display = 'none';
      return;
    }
    var inicio = R.paginaCargada * R.PAGINA;
    var nodos = [];
    for (var i = inicio; i < inicio + R.PAGINA; i++) {
      var producto = R.listaBase[i % R.listaBase.length];
      var ciclo = Math.floor(i / R.listaBase.length);
      var vistaId = ciclo ? producto.id + '~' + ciclo : producto.id;
      R.mapaVista[vistaId] = producto;
      nodos.push(tarjeta(producto, vistaId));
    }
    var grid = $('#grid-productos');
    grid.insertAdjacentHTML('beforeend', nodos.join(''));
    var nuevas = Array.prototype.slice.call(grid.children, -nodos.length);
    Componentes.engancharImagenes(grid);
    Iconos.pintar(grid);
    animarTarjetas(nuevas);
    R.paginaCargada += 1;
    $('#fin-lista').style.display = '';
  }

  function cargarMas() {
    if (!R.listaBase.length) return;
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
    if (R.listaBase.length) R.observadorFin.observe(fin);
  }

  async function renderInicio() {
    var token = ++R.solicitudApi;
    R.catalogoActivo = R.productosReales.length ? R.productosReales : Datos.PRODUCTOS;
    R.fuenteDatos = R.productosReales.length ? 'ofertas reales' : 'catálogo de ejemplo';

    if (estado.consulta && W.CazaApi && !R.productosReales.length) {
      $('#fuente-datos').textContent = 'buscando…';
      try {
        var respuesta = await W.CazaApi.buscar(estado.consulta, Datos.PRODUCTOS);
        if (token !== R.solicitudApi) return;
        if (respuesta.productos.length) {
          R.catalogoActivo = respuesta.productos;
          R.fuenteDatos = respuesta.aviso ? 'API con datos de ejemplo' : 'API';
        }
      } catch (error) {
        if (token !== R.solicitudApi) return;
        R.fuenteDatos = 'catálogo local (API no disponible)';
      }
    }
    $('#fuente-datos').textContent = R.fuenteDatos;

    var consultaFiltro = R.fuenteDatos.indexOf('API') === 0 ? '' : estado.consulta;
    R.listaBase = Filtros.buscar(R.catalogoActivo, {
      consulta: consultaFiltro,
      categoria: 'Todas',
      precio: 'todos',
      tiendas: [],
      orden: 'precio',
    });
    animarConteo($('#conteo-ofertas'), R.listaBase.length);
    $('#grid-productos').innerHTML = '';
    R.mapaVista = {};
    R.paginaCargada = 0;
    $('#vacio-busqueda').hidden = R.listaBase.length > 0;
    $('#fin-lista').style.display = R.listaBase.length ? '' : 'none';
    if (R.listaBase.length) pintarPagina();
    observarFin();
  }

  async function cargarOfertasReales() {
    var modulo = W.CazaOfertas;
    if (!modulo) return;
    var datos = await modulo.cargar();
    if (!datos) return;
    R.reales = datos;
    R.productosReales = datos.ofertas.map(ofertaRealAProducto);
    try {
      var series = await modulo.cargarHistorial();
      if (series) R.historialReal = series;
    } catch (error) {}
    renderInicio();
    App.renderTodo();
  }

  App.renderInicio = renderInicio;
  App.cargarOfertasReales = cargarOfertasReales;
  App.tarjeta = tarjeta;
})(window.CazaApp);
