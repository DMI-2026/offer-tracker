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
  // «Limpiar búsqueda» o, con una categoría elegida, «Quitar filtros».
  $('#btn-limpiar-busqueda').addEventListener('click', function () {
    inputBusqueda.value = '';
    estado.consulta = '';
    estado.categoria = 'Todas';
    btnLimpiar.hidden = true;
    renderInicio();
  });
  $('#btn-reintentar').addEventListener('click', function () {
    return cargarOfertasReales();
  });


/* ---------- Filtro por categoría (#122) ---------- */

  var cajaChips = $('#chips-categoria');

  /** Un chip: botón real con aria-pressed; el nombre va escapado. */
  function htmlChip(nombre, cantidad, activo) {
    return (
      '<button class="chip-categoria" type="button" data-categoria="' + esc(nombre) + '"' +
      ' aria-pressed="' + (activo ? 'true' : 'false') + '"' +
      ' aria-label="' + esc(nombre + ', ' + Util.plural(cantidad, 'oferta')) + '">' +
      '<span class="chip-nombre">' + esc(nombre) + '</span>' +
      '<span class="chip-conteo" aria-hidden="true">' + esc(cantidad) + '</span></button>'
    );
  }

  /**
   * «Todas» + las categorías de las ofertas cargadas (por cantidad). Conserva
   * el desplazamiento de la fila y el foco si el usuario venía de un chip.
   */
  function pintarCategorias() {
    var cuentas = R.estadoFeed === 'listo' ? Filtros.categorias(R.catalogoActivo) : [];
    R.categoriasActuales = cuentas.map(function (c) { return c.nombre; });
    if (estado.categoria !== 'Todas' && R.categoriasActuales.indexOf(estado.categoria) === -1) {
      estado.categoria = 'Todas';
    }
    cajaChips.hidden = !cuentas.length;
    if (!cuentas.length) {
      cajaChips.innerHTML = '';
      return;
    }
    var izquierda = cajaChips.scrollLeft;
    cajaChips.innerHTML = htmlChip('Todas', R.catalogoActivo.length, estado.categoria === 'Todas') +
      cuentas.map(function (c) {
        return htmlChip(c.nombre, c.cantidad, estado.categoria === c.nombre);
      }).join('');
    cajaChips.scrollLeft = izquierda;
  }

  cajaChips.addEventListener('click', function (evento) {
    var boton = evento.target && evento.target.closest
      ? evento.target.closest('button[data-categoria]')
      : null;
    if (!boton) return;
    var elegida = boton.dataset.categoria;
    // Solo «Todas» o una categoría que exista en las ofertas cargadas.
    if (elegida !== 'Todas' && (R.categoriasActuales || []).indexOf(elegida) === -1) return;
    estado.categoria = elegida;
    renderInicio();
    var activo = cajaChips.querySelector('[aria-pressed="true"]');
    if (activo && activo.focus) activo.focus({ preventScroll: true });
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
    var hayCategoria = estado.categoria !== 'Todas';
    var texto;
    if (estado.consulta && hayCategoria) {
      texto = 'Sin resultados para «' + estado.consulta + '» en la categoría «' + estado.categoria + '».';
    } else if (estado.consulta) {
      texto = 'Sin resultados en las ofertas de hoy para «' + estado.consulta + '».';
    } else if (hayCategoria) {
      texto = 'No hay ofertas en la categoría «' + estado.categoria + '».';
    } else {
      texto = 'Hoy no hay ofertas publicadas. Vuelve más tarde.';
    }
    $('#vacio-busqueda-texto').textContent = texto;
    $('#btn-limpiar-busqueda').textContent = hayCategoria ? 'Quitar filtros' : 'Limpiar búsqueda';
    $('#btn-limpiar-busqueda').hidden = !estado.consulta && !hayCategoria;
  }

  function renderInicio() {
    // Solo ofertas reales de datos/ofertas.json; nunca el catálogo de ejemplo.
    R.catalogoActivo = R.productosReales;
    var etiquetas = { cargando: 'cargando…', error: 'sin datos', listo: R.fuenteDatos };
    $('#fuente-datos').textContent = etiquetas[R.estadoFeed] || '';
    pintarCategorias();
    // Búsqueda, categoría y tienda se combinan; cambiar cualquiera reinicia la paginación.
    R.listaBase = R.estadoFeed === 'listo'
      ? Filtros.buscar(R.catalogoActivo, {
          consulta: estado.consulta,
          categoria: estado.categoria,
          precio: 'todos',
          tiendas: estado.tiendas,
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
