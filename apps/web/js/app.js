/* Arranque de la app web de Cazaofertas.
 *
 * Cablea los módulos compartidos (datos, filtros, estado, cuentas y
 * componentes) con el marcado de index.html. La cuenta es real y la gestiona
 * Firebase Auth (REST); los guardados y alertas viven en este dispositivo.
 */
(function () {
  'use strict';

  var W = window;
  var Datos = W.CazaDatos;
  var Util = W.CazaUtil;
  var Estado = W.CazaEstado;
  var Filtros = W.CazaFiltros;
  var Cuentas = W.CazaCuentas;
  var Componentes = W.CazaComponentes;
  var Producto = W.CazaProducto;
  var Navegacion = W.CazaNavegacion;
  var Iconos = W.CazaIconos;
  var Auth = W.CazaAuth;
  var Avisos = W.CazaAvisos;

  if (!Datos || !Util || !Estado || !Filtros || !Cuentas || !Iconos) return;
  Iconos.pintar(document);

  function $(selector, raiz) {
    return (raiz || document).querySelector(selector);
  }
  function esc(texto) {
    return String(texto == null ? '' : texto)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  var almacen = Cuentas.crearAlmacen(W.localStorage, 'cazaofertas.v1');
  var guardado = almacen.leer();
  var catalogoActivo = Datos.PRODUCTOS;
  var fuenteDatos = 'catálogo local';
  var solicitudApi = 0;
  var reales = null;
  var productosReales = [];
  var estado = {
    consulta: '',
    categoria: 'Todas',
    precio: 'todos',
    tiendas: [],
    orden: 'precio',
    favoritos: Array.isArray(guardado.favoritos) ? guardado.favoritos : [],
    alertas: Array.isArray(guardado.alertas) ? guardado.alertas : [],
    snapshots: guardado.snapshots && typeof guardado.snapshots === 'object' ? guardado.snapshots : {},
    sesion: null,
    vista: 'inicio',
  };

  function persistir() {
    almacen.guardar({
      favoritos: estado.favoritos,
      alertas: estado.alertas,
      snapshots: estado.snapshots,
    });
  }

  var toast = document.createElement('div');
  toast.className = 'toast';
  toast.setAttribute('role', 'status');
  document.body.appendChild(toast);
  var temporizadorToast;
  function avisar(texto) {
    toast.textContent = texto;
    toast.classList.add('visible');
    W.clearTimeout(temporizadorToast);
    temporizadorToast = W.setTimeout(function () {
      toast.classList.remove('visible');
    }, 2600);
  }

  function animarConteo(elemento, total) {
    var desde = Number(elemento.dataset.valor || 0);
    elemento.dataset.valor = String(total);
    elemento.classList.remove('animando');
    void elemento.offsetWidth;
    elemento.classList.add('animando');
    var inicio = performance.now();
    function paso(ahora) {
      var t = Math.min(1, (ahora - inicio) / 380);
      var valor = Math.round(desde + (total - desde) * t);
      elemento.textContent = valor + ' de ' + catalogoActivo.length + ' productos';
      if (t < 1) W.requestAnimationFrame(paso);
    }
    W.requestAnimationFrame(paso);
  }

  /* ---------- Búsqueda ---------- */

  var inputBusqueda = $('#input-busqueda');
  var btnLimpiar = $('#btn-limpiar');
  var temporizadorBusqueda;

  function aplicarBusqueda() {
    estado.consulta = inputBusqueda.value;
    btnLimpiar.hidden = !inputBusqueda.value;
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

  /* ---------- Animaciones (sin dependencias) ---------- */

  function movimientoActivo() {
    return !(W.matchMedia && W.matchMedia('(prefers-reduced-motion: reduce)').matches);
  }

  function animarTarjetas(nodos) {
    if (!movimientoActivo()) return;
    Array.prototype.forEach.call(nodos, function (nodo, indice) {
      if (!nodo.animate) return;
      nodo.animate(
        [
          { opacity: 0, transform: 'translateY(14px) scale(.97)' },
          { opacity: 1, transform: 'none' },
        ],
        { duration: 420, delay: indice * 30, easing: 'cubic-bezier(.22,1,.36,1)', fill: 'backwards' }
      );
    });
  }

  function animarPanelFicha(panel) {
    if (!movimientoActivo() || !panel || !panel.animate) return;
    panel.animate(
      [
        { opacity: 0, transform: 'translateY(30px) scale(.97)' },
        { opacity: 1, transform: 'none' },
      ],
      { duration: 480, easing: 'cubic-bezier(.34,1.56,.64,1)' }
    );
    var hero = $('#sheet-panel .sheet-hero');
    if (hero && hero.animate) {
      hero.animate(
        [{ opacity: 0, transform: 'scale(1.05)' }, { opacity: 1, transform: 'none' }],
        { duration: 600, easing: 'ease-out' }
      );
    }
  }

  /** Burbuja que nace en el punto del clic y se desvanece. */
  function burbujaEn(x, y) {
    if (!movimientoActivo()) return;
    var b = document.createElement('span');
    b.className = 'burbuja';
    b.style.left = x + 'px';
    b.style.top = y + 'px';
    document.body.appendChild(b);
    if (!b.animate) {
      b.remove();
      return;
    }
    var animacion = b.animate(
      [
        { transform: 'scale(.2)', opacity: .8 },
        { transform: 'scale(1.6)', opacity: 0 },
      ],
      { duration: 650, easing: 'ease-out' }
    );
    animacion.onfinish = function () {
      b.remove();
    };
  }

  /* ---------- Tarjetas, ficha y listas ---------- */

  function tarjeta(producto, vistaId) {
    var mejor = Estado.mejor(producto);
    var ahorro = Estado.ahorroPct(producto);
    var fav = Cuentas.esFavorito(estado.favoritos, producto.id);
    var tiendas = Estado.ordenadas(producto).slice(0, 3).map(function (oferta) {
      return '<span title="' + esc(Datos.TIENDAS[oferta.t].nombre) + '" data-icono="' + esc(Datos.TIENDAS[oferta.t].icono) + '"></span>';
    }).join('');
    return (
      '<article class="card" data-producto="' + esc(vistaId) + '" tabindex="0" role="button" aria-label="Ver ' + esc(producto.nombre) + '">' +
      '<div class="card-img">' + Componentes.crearImagen(producto.img, producto.nombre) +
      (ahorro > 0 ? '<span class="descuento">−' + ahorro + '%</span>' : '') +
      '<button class="card-fav' + (fav ? ' activo' : '') + '" type="button" data-fav="' + esc(producto.id) + '" aria-label="' + (fav ? 'Quitar de guardados' : 'Guardar producto') + '" data-icono="heart"></button>' +
      '</div><div class="card-cuerpo"><div class="card-nombre">' + esc(producto.nombre) + '</div>' +
      '<div class="card-precio"><strong>' + esc(Util.pesos(mejor.precio)) + '</strong><span>' + esc(Datos.TIENDAS[mejor.t].nombre) + '</span></div>' +
      '<div class="tiendas-mini">' + tiendas + '</div></div></article>'
    );
  }

  var PAGINA = 12;
  var listaBase = [];
  var paginaCargada = 0;
  var mapaVista = {};
  var observadorFin = null;

  /** Agrega la siguiente página; cuando la lista se agota, vuelve a empezar. */
  function pintarPagina() {
    if (!listaBase.length) return;
    var inicio = paginaCargada * PAGINA;
    var nodos = [];
    for (var i = inicio; i < inicio + PAGINA; i++) {
      var producto = listaBase[i % listaBase.length];
      var ciclo = Math.floor(i / listaBase.length);
      var vistaId = ciclo ? producto.id + '~' + ciclo : producto.id;
      mapaVista[vistaId] = producto;
      nodos.push(tarjeta(producto, vistaId));
    }
    var grid = $('#grid-productos');
    grid.insertAdjacentHTML('beforeend', nodos.join(''));
    var nuevas = Array.prototype.slice.call(grid.children, -nodos.length);
    Componentes.engancharImagenes(grid);
    Iconos.pintar(grid);
    animarTarjetas(nuevas);
    paginaCargada += 1;
    $('#fin-lista').style.display = '';
  }

  function cargarMas() {
    if (!listaBase.length) return;
    pintarPagina();
  }

  function observarFin() {
    var fin = $('#fin-lista');
    if (!fin) return;
    if (!W.IntersectionObserver) return;
    if (!observadorFin) {
      observadorFin = new W.IntersectionObserver(function (entradas) {
        if (entradas[0] && entradas[0].isIntersecting) cargarMas();
      }, { rootMargin: '700px 0px' });
    }
    observadorFin.disconnect();
    if (listaBase.length) observadorFin.observe(fin);
  }

  async function renderInicio() {
    var token = ++solicitudApi;
    catalogoActivo = productosReales.length ? productosReales : Datos.PRODUCTOS;
    fuenteDatos = productosReales.length ? 'ofertas reales' : 'catálogo de ejemplo';

    if (estado.consulta && W.CazaApi && !productosReales.length) {
      $('#fuente-datos').textContent = 'buscando…';
      try {
        var respuesta = await W.CazaApi.buscar(estado.consulta, Datos.PRODUCTOS);
        if (token !== solicitudApi) return;
        if (respuesta.productos.length) {
          catalogoActivo = respuesta.productos;
          fuenteDatos = respuesta.aviso ? 'API con datos de ejemplo' : 'API';
        }
      } catch (error) {
        if (token !== solicitudApi) return;
        fuenteDatos = 'catálogo local (API no disponible)';
      }
    }
    $('#fuente-datos').textContent = fuenteDatos;

    var consultaFiltro = fuenteDatos.indexOf('API') === 0 ? '' : estado.consulta;
    listaBase = Filtros.buscar(catalogoActivo, {
      consulta: consultaFiltro,
      categoria: 'Todas',
      precio: 'todos',
      tiendas: [],
      orden: 'precio',
    });
    animarConteo($('#conteo-ofertas'), listaBase.length);
    $('#grid-productos').innerHTML = '';
    mapaVista = {};
    paginaCargada = 0;
    $('#vacio-busqueda').hidden = listaBase.length > 0;
    $('#fin-lista').style.display = listaBase.length ? '' : 'none';
    if (listaBase.length) pintarPagina();
    observarFin();
  }

  function renderFavoritos() {
    var productos = estado.favoritos.map(productoPorId).filter(Boolean);
    $('#conteo-favoritos').textContent = productos.length + ' guardados';
    $('#lista-favoritos').innerHTML = productos.length
      ? productos.map(function (producto) {
          return '<div class="fila"><img src="' + esc(producto.img) + '" alt="" loading="lazy">' +
            '<div class="fila-info"><h4>' + esc(producto.nombre) + '</h4><p>' + esc(producto.marca) + '</p>' +
            '<span class="precio">' + esc(Util.pesos(Estado.precioMin(producto))) + '</span></div>' +
            '<div class="fila-acciones"><button class="icono-mini" type="button" data-ver="' + esc(producto.id) + '" aria-label="Ver ficha" data-icono="flecha"></button>' +
            '<button class="icono-mini" type="button" data-quitar-fav="' + esc(producto.id) + '" aria-label="Quitar de favoritos" data-icono="x"></button></div></div>';
        }).join('')
      : '<div class="vacio"><div class="vacio-icono" data-icono="heart"></div><p>Aún no guardas productos.</p></div>';
    Iconos.pintar($('#lista-favoritos'));
    Componentes.engancharImagenes($('#lista-favoritos'));
  }

  function revisarAvisos() {
    if (!Avisos || !Avisos.soportadas() || Avisos.permiso() !== 'granted') return;
    var cambio = false;
    estado.alertas.forEach(function (alerta) {
      if (alerta.activa === false || alerta.notificada) return;
      var producto = productoPorId(alerta.productoId);
      if (!producto) return;
      var precio = Estado.precioMin(producto);
      if (precio > alerta.objetivo) return;
      var enviado = Avisos.mostrar(
        'Precio alcanzado',
        producto.nombre + ' ya está en ' + Util.pesos(precio) + ' (objetivo ' + Util.pesos(alerta.objetivo) + ').'
      );
      if (enviado) {
        alerta.notificada = true;
        cambio = true;
      }
    });
    if (cambio) persistir();
  }

  function renderAlertas() {
    $('#conteo-alertas').textContent = estado.alertas.length + ' alertas';
    var aviso = $('#aviso-avisos');
    if (aviso) {
      var permisoAvisos = Avisos && Avisos.soportadas() ? Avisos.permiso() : 'no-soportado';
      var mostrarAviso = estado.alertas.length > 0 && permisoAvisos !== 'granted' && permisoAvisos !== 'no-soportado';
      aviso.hidden = !mostrarAviso;
      var textoAviso = aviso.querySelector('p');
      if (textoAviso) {
        textoAviso.textContent =
          permisoAvisos === 'denied'
            ? 'Los avisos están bloqueados en este navegador. Habilítalos en los ajustes del sitio para recibirlos.'
            : 'Activa los avisos del navegador para enterarte cuando se alcance tu precio objetivo.';
      }
      var botonAviso = $('#btn-activar-avisos');
      if (botonAviso) botonAviso.hidden = permisoAvisos === 'denied';
    }
    $('#lista-alertas').innerHTML = estado.alertas.length
      ? estado.alertas.map(function (alerta) {
          var producto = productoPorId(alerta.productoId);
          if (!producto) return '';
          var alcanzado = Estado.precioMin(producto) <= alerta.objetivo;
          return '<div class="fila"><img src="' + esc(producto.img) + '" alt="" loading="lazy">' +
            '<div class="fila-info"><h4>' + esc(producto.nombre) + '</h4><p>Precio objetivo ' + esc(Util.pesos(alerta.objetivo)) + '</p>' +
            '<span class="etiqueta' + (alcanzado ? ' alcanzado' : '') + '">' + (alcanzado ? 'Precio alcanzado' : alerta.activa ? 'Activa' : 'Pausada') + '</span></div>' +
            '<div class="fila-acciones"><button class="interruptor' + (alerta.activa ? ' activo' : '') + '" type="button" data-alerta-toggle="' + esc(alerta.id) + '" aria-label="Activar o pausar alerta" aria-pressed="' + !!alerta.activa + '"></button>' +
            '<button class="icono-mini" type="button" data-alerta-borrar="' + esc(alerta.id) + '" aria-label="Borrar alerta" data-icono="x"></button></div></div>';
        }).join('')
      : '<div class="vacio"><div class="vacio-icono" data-icono="bell"></div><p>Crea una alerta desde la ficha de un producto.</p></div>';
    Iconos.pintar($('#lista-alertas'));
    revisarAvisos();
  }

  function cerrarSesionApp() {
    if (Auth) Auth.cerrarSesion();
    estado.sesion = null;
    renderCuenta();
    renderPerfil();
    avisar('Sesión cerrada.');
  }

  function renderPerfil() {
    var contenedor = $('#perfil-contenido');
    if (!estado.sesion) {
      contenedor.innerHTML =
        '<div class="perfil-form"><h3>Inicia sesión</h3>' +
        '<p>Tu cuenta es real y la gestiona Firebase. Tus guardados y alertas se quedan en este dispositivo.</p>' +
        '<button class="btn btn-amarillo btn-bloque" id="btn-entrar" type="button">Entrar</button></div>';
      $('#btn-entrar').addEventListener('click', function () {
        abrirAuth('login');
      });
      return;
    }
    var verificado = !!estado.sesion.verificado;
    contenedor.innerHTML =
      '<div class="perfil-tarjeta"><div class="perfil-avatar" data-icono="user"></div>' +
      '<h3>' + esc(estado.sesion.nombre || estado.sesion.correo) + '</h3>' +
      '<p>' + esc(estado.sesion.correo) + '</p>' +
      '<span class="etiqueta' + (verificado ? ' alcanzado' : '') + '">' + (verificado ? 'Correo verificado' : 'Correo sin verificar') + '</span></div>' +
      '<div class="perfil-stats"><div class="caja"><strong>' + estado.favoritos.length + '</strong><span>Guardados</span></div>' +
      '<div class="caja"><strong>' + estado.alertas.length + '</strong><span>Alertas</span></div>' +
      '<div class="caja"><strong>' + catalogoActivo.length + '</strong><span>Productos</span></div></div>' +
      (verificado ? '' : '<button class="btn btn-fantasma btn-bloque" id="btn-verificar" type="button">Reenviar correo de verificación</button>') +
      '<div class="bloque-opciones">' +
      '<div class="opcion"><span class="op-ico" data-icono="privacidad"></span><span class="op-txt"><b>Privacidad</b><small>La cuenta la gestiona Firebase Auth. Guardados y alertas viven solo en este navegador.</small></span></div>' +
      '<button class="opcion" id="btn-salir" type="button"><span class="op-ico" data-icono="salir"></span><span class="op-txt"><b>Cerrar sesión</b><small>Vuelve a la vista pública.</small></span><span class="ico" data-icono="flecha"></span></button>' +
      '</div><p class="version">Cazaofertas v1.0 · web</p>';
    Iconos.pintar(contenedor);
    if (!verificado && $('#btn-verificar')) {
      $('#btn-verificar').addEventListener('click', async function () {
        var boton = $('#btn-verificar');
        boton.disabled = true;
        try {
          await Auth.verificarCorreo();
          avisar('Te enviamos otro correo de verificación.');
        } catch (error) {
          avisar(Auth.mapearError(error));
        } finally {
          boton.disabled = false;
        }
      });
    }
    $('#btn-salir').addEventListener('click', cerrarSesionApp);
  }

  function mostrarImagenesFeed() {
    return W.CAZA_MOSTRAR_IMAGENES_FEED === true;
  }

  function claveTiendaReal(nombre) {
    var mapa = {
      amazon: 'amazon',
      'mercado libre': 'mercado',
      liverpool: 'liverpool',
      walmart: 'walmart',
      coppel: 'coppel',
      sears: 'sears',
      steam: 'tag',
      'bodega aurrera': 'cart',
    };
    var llave = mapa[String(nombre || '').toLowerCase()] ||
      'real-' + String(nombre || 'tienda').toLowerCase().replace(/[^a-z0-9]+/g, '-');
    if (!Datos.TIENDAS[llave]) {
      Datos.TIENDAS[llave] = { nombre: nombre || 'Tienda', icono: 'tag' };
    }
    return llave;
  }

  function ofertaRealAProducto(oferta, indice) {
    var modulo = W.CazaOfertas;
    var minutos = modulo && modulo.minutosDesde
      ? modulo.minutosDesde(oferta.fecha || (reales && reales.actualizadoEn))
      : null;
    var tienda = claveTiendaReal(oferta.tienda);
    return {
      id: 'real-' + (oferta.id || indice),
      nombre: oferta.titulo || 'Oferta real',
      marca: oferta.tienda || 'Tienda',
      categoria: oferta.categoria || 'Otros',
      img:
        mostrarImagenesFeed() && modulo
          ? modulo.imagenProxy(oferta.imagen)
          : '',
      desc: 'Oferta real publicada en ' + (oferta.tienda || 'la tienda') + '.',
      enlace: oferta.enlace || '',
      clave: oferta.clave || String(oferta.enlace || '').split('-').pop(),
      ofertas: [{
        t: tienda,
        precio: oferta.precioCentavos,
        envio: 0,
        sinEnvio: true,
        hace: minutos == null ? 0 : minutos,
      }],
    };
  }

  async function cargarOfertasReales() {
    var modulo = W.CazaOfertas;
    if (!modulo) return;
    var datos = await modulo.cargar();
    if (!datos) return;
    reales = datos;
    productosReales = datos.ofertas.map(ofertaRealAProducto);
    try {
      var series = await modulo.cargarHistorial();
      if (series) historialReal = series;
    } catch (error) {}
    renderInicio();
    renderAlertas();
  }

  async function restaurarSesion() {
    if (!Auth) return;
    var guardada = Auth.sesionGuardada();
    if (!guardada) return;
    estado.sesion = guardada;
    renderCuenta();
    renderPerfil();
    try {
      var vigente = await Auth.sesionValida();
      if (!vigente) {
        estado.sesion = null;
        renderCuenta();
        renderPerfil();
        return;
      }
      estado.sesion = vigente;
      renderCuenta();
      renderPerfil();
      var actualizada = await Auth.actualizarVerificacion();
      if (actualizada) {
        estado.sesion = actualizada;
        renderCuenta();
        renderPerfil();
      }
    } catch (error) {}
  }

  function renderCuenta() {
    var etiqueta = $('#cuenta-txt');
    var salir = $('#btn-salir-header');
    if (salir) salir.hidden = !estado.sesion;
    if (!etiqueta) return;
    if (estado.sesion) {
      var nombre = (estado.sesion.nombre || estado.sesion.correo || '').split('@')[0];
      etiqueta.textContent = nombre.charAt(0).toUpperCase() + nombre.slice(1);
    } else {
      etiqueta.textContent = 'Ingresa';
    }
  }

  function renderTodo() {
    renderCuenta();
    renderFavoritos();
    renderAlertas();
    renderGuardados();
    renderPerfil();
  }

  /* ---------- Ficha de producto ---------- */

  var sheet = document.createElement('div');
  sheet.className = 'sheet';
  sheet.id = 'sheet-producto';
  sheet.innerHTML =
    '<div class="sheet-fondo" data-cerrar-ficha></div>' +
    '<div class="sheet-panel" id="sheet-panel" role="dialog" aria-modal="true" aria-label="Ficha de producto"></div>';
  document.body.appendChild(sheet);
  var trampaFicha = Producto.crearTrampaFoco($('#sheet-panel'), {
    botonCerrar: null,
    alCerrar: function () {
      document.body.style.overflow = '';
    },
  });

  /** Acción que quedó pendiente de iniciar sesión. */
  var intencionPendiente = null;

  function retomarIntencion() {
    var accion = intencionPendiente;
    intencionPendiente = null;
    if (typeof accion === 'function') setTimeout(accion, 220);
  }

  /* ---------- Guardados (favoritos) ---------- */

  function productoPorId(id) {
    var llave = String(id == null ? '' : id);
    if (mapaVista[llave]) return mapaVista[llave];
    if (estado.snapshots[llave]) return estado.snapshots[llave];
    var base = llave.split('~')[0];
    return Estado.porId(catalogoActivo, base) ||
      Estado.porId(productosReales, base) ||
      Estado.porId(Datos.PRODUCTOS, base) ||
      estado.snapshots[base] || null;
  }

  /** Guarda o quita un producto de guardados y refresca la interfaz. */
  function alternarGuardado(producto) {
    if (!producto) return false;
    estado.favoritos = Cuentas.alternarFavorito(estado.favoritos, producto.id);
    var guardado = Cuentas.esFavorito(estado.favoritos, producto.id);
    if (guardado) estado.snapshots[producto.id] = producto;
    else delete estado.snapshots[producto.id];
    persistir();
    renderTodo();
    refrescarCorazones(producto.id, guardado);
    avisar(guardado ? 'Guardado en tus productos.' : 'Quitado de guardados.');
    return guardado;
  }

  function refrescarCorazones(id, activo) {
    var nodos = document.querySelectorAll('[data-fav="' + id + '"]');
    Array.prototype.forEach.call(nodos, function (nodo) {
      nodo.classList.toggle('activo', activo);
      nodo.setAttribute('aria-label', activo ? 'Quitar de guardados' : 'Guardar producto');
    });
  }

  function renderGuardados() {
    var numero = $('#guardados-num');
    if (!numero) return;
    var total = estado.favoritos.length;
    numero.textContent = String(total);
    numero.hidden = total === 0;
  }

  var BUSQUEDA_TIENDA = {
    amazon: 'https://www.amazon.com.mx/s?k=',
    liverpool: 'https://www.liverpool.com.mx/tienda?s=',
    mercado: 'https://listado.mercadolibre.com.mx/',
    walmart: 'https://www.walmart.com.mx/search?q=',
    coppel: 'https://www.coppel.com/SearchDisplay?searchTerm=',
    sears: 'https://www.sears.com.mx/search?q=',
  };

  /** Enlace público del producto: la oferta real o la búsqueda en su tienda. */
  function enlaceDeProducto(producto, oferta) {
    if (!producto) return null;
    if (producto.enlace) return producto.enlace;
    var base = oferta && BUSQUEDA_TIENDA[oferta.t];
    if (!base) return null;
    var nombre = producto.nombre || '';
    return base + encodeURIComponent(nombre);
  }

  function irALaPagina(producto, oferta) {
    var enlace = enlaceDeProducto(producto, oferta);
    if (!enlace) {
      avisar('Esta oferta todavía no tiene página disponible.');
      return;
    }
    W.open(enlace, '_blank', 'noopener,noreferrer');
  }

  var historialReal = {};

  function fechaCorta(iso) {
    var partes = String(iso || '').split('-');
    if (partes.length !== 3) return '';
    return partes[2] + '/' + partes[1];
  }

  /** Gráfica con los precios registrados de verdad para esa oferta. */
  function graficaReal(serie) {
    var precios = serie.map(function (punto) {
      return punto.p;
    });
    var min = Math.min.apply(null, precios);
    var max = Math.max.apply(null, precios);
    var rango = max - min || 1;
    var coords = precios.map(function (valor, i) {
      var x = (i / (precios.length - 1)) * 300;
      var y = 110 - ((valor - min) / rango) * 96;
      return x.toFixed(1) + ',' + y.toFixed(1);
    }).join(' ');
    return '<div class="grafica"><svg viewBox="0 0 300 120" role="img" aria-label="Historial de precio">' +
      '<polyline id="linea-historial" fill="none" stroke="var(--amarillo-hondo)" stroke-width="3" points="' + coords + '"/></svg>' +
      '<div class="leyenda"><span>' + fechaCorta(serie[0].d) + '</span><span>' + fechaCorta(serie[serie.length - 1].d) + '</span></div></div>';
  }

  function bloqueHistorial(producto) {
    var clave = producto.clave;
    if (!clave) return '';
    var serie = Array.isArray(historialReal[clave]) ? historialReal[clave] : [];
    if (!serie.length) {
      return '<div class="bloque"><h3>Historial de precio</h3>' +
        '<p class="nota">Aún no hay historial para esta oferta.</p></div>';
    }
    if (serie.length === 1) {
      return '<div class="bloque"><h3>Historial de precio</h3>' +
        '<p class="nota">Precio registrado hoy: <strong>' + esc(Util.pesos(serie[0].p)) + '</strong>. ' +
        'El historial se completa con los próximos días; mañana ya debería aparecer la línea.</p></div>';
    }
    var primero = serie[0].p;
    var ultimo = serie[serie.length - 1].p;
    var delta = Math.round(((ultimo - primero) / primero) * 100);
    return '<div class="bloque"><h3>Historial de precio</h3>' +
      '<div class="grafica-cab"><strong>' + esc(Util.pesos(ultimo)) + '</strong><span class="' + (delta <= 0 ? 'baja' : 'sube') + '">' + (delta <= 0 ? '−' : '+') + Math.abs(delta) + '%</span></div>' +
      graficaReal(serie) +
      '<p class="nota-precios"><span class="ico" data-icono="alerta"></span> Precio registrado en ' + serie.length + ' días distintos.</p></div>';
  }

  function abrirFicha(id, evento) {
    var producto = productoPorId(id);
    if (!producto) return;
    var mejor = Estado.mejor(producto);
    var ahorro = Estado.ahorroPct(producto);
    var esReal = !!producto.enlace;
    var ofertas = Estado.ordenadas(producto).map(function (oferta) {
      var esMejor = oferta === mejor;
      var envio = oferta.sinEnvio
        ? ''
        : (oferta.envio ? ' · envío ' + Util.pesos(oferta.envio) : ' · envío gratis');
      return '<div class="fila-tienda' + (esMejor && !esReal ? ' mejor' : '') + '">' +
        '<span class="ico" data-icono="' + esc(Datos.TIENDAS[oferta.t].icono) + '"></span>' +
        '<div class="datos"><b>' + esc(Datos.TIENDAS[oferta.t].nombre) + '</b><small>' + esc(Util.hace(oferta.hace)) + envio + '</small></div>' +
        '<div class="costo"><strong>' + esc(Util.pesos(oferta.precio)) + '</strong>' + (esMejor && !esReal ? '<em>MEJOR PRECIO</em>' : '') + '</div>' +
        '<button class="btn-tienda' + (esMejor ? ' mejor' : '') + '" type="button" data-ir="' + esc(producto.id) + '" data-tienda="' + esc(oferta.t) + '">Ir a la página<span class="ico" data-icono="flecha"></span></button>' +
        '</div>';
    }).join('');

    var esFav = Cuentas.esFavorito(estado.favoritos, producto.id);
    $('#sheet-panel').innerHTML =
      '<div class="sheet-hero">' +
      Componentes.crearImagen(producto.img, producto.nombre, { cargando: 'eager' }) +
      (ahorro ? '<span class="sheet-sello">−' + ahorro + '%</span>' : '') +
      '<button class="sheet-cerrar" id="ficha-cerrar" type="button" aria-label="Cerrar ficha" data-icono="x"></button>' +
      '</div>' +
      '<div class="sheet-cuerpo">' +
      '<div class="sheet-fila">' +
      '<div class="chips-mini"><span>' + esc(producto.categoria) + '</span><span>' + esc(producto.marca) + '</span></div>' +
      '<div class="sheet-botones">' +
      '<button class="accion-pill" id="ficha-compartir" type="button"><span class="ico" data-icono="share"></span>Compartir</button>' +
      '</div></div>' +
      '<h2>' + esc(producto.nombre) + '</h2><p class="sheet-desc">' + esc(producto.desc) + '</p>' +
      '<div class="mejor-precio"><div class="arriba"><span class="mini">' + (esReal ? 'PRECIO PUBLICADO' : 'MEJOR PRECIO HOY') + '</span>' +
      (ahorro && !esReal ? '<span class="ahorro-mini">−' + ahorro + '%</span>' : '') + '</div>' +
      '<div class="monto"><strong>' + esc(Util.pesos(mejor.precio)) + '</strong><span>en ' + esc(Datos.TIENDAS[mejor.t].nombre) + '</span></div>' +
      '<div class="pie">' + esc(Util.hace(mejor.hace)) + '</div></div>' +
      '<div class="acciones-compra">' +
      '<button class="btn ' + (esFav ? 'btn-fantasma' : 'btn-amarillo') + ' btn-bloque" id="ficha-guardar" type="button"><span class="ico" data-icono="heart"></span>' + (esFav ? 'Guardado' : 'Guardar producto') + '</button>' +
      '</div>' +
      '<div class="bloque"><h3>' + (esReal ? 'Dónde verla' : 'Ofertas comparadas') + '</h3>' + ofertas +
      (esReal ? '<p class="nota-precios">Fuente: Promodescuentos. Verifica el precio en la publicación original.</p>' : '') +
      '</div>' +
      bloqueHistorial(producto) +
      '<div class="bloque alerta-form"><h3>Precio objetivo</h3>' +
      '<p>Guarda tu precio objetivo y revísalo cuando quieras.</p>' +
      '<div class="alerta-linea">' +
      '<input id="alerta-objetivo" type="number" min="1" step="1" placeholder="Precio objetivo" aria-label="Precio objetivo en pesos">' +
      '<button class="btn btn-amarillo" id="ficha-alerta" type="button">Avisarme</button>' +
      '</div>' +
      '<p class="nota">Se guarda en este dispositivo.</p></div></div>';
    Iconos.pintar($('#sheet-panel'));
    Componentes.engancharImagenes($('#sheet-panel'));

    sheet.classList.add('abierto');
    document.body.style.overflow = 'hidden';
    if (evento && evento.type === 'click') burbujaEn(evento.clientX, evento.clientY);
    animarPanelFicha($('#sheet-panel'));
    trampaFicha.abrir();

    var linea = $('#linea-historial');
    if (linea && movimientoActivo() && linea.getTotalLength && linea.animate) {
      var largo = linea.getTotalLength();
      if (largo) {
        linea.style.strokeDasharray = String(largo);
        linea.animate(
          [{ strokeDashoffset: largo }, { strokeDashoffset: 0 }],
          { duration: 900, delay: 250, easing: 'ease-out' }
        ).onfinish = function () {
          linea.style.strokeDasharray = '';
          linea.style.strokeDashoffset = '';
        };
      }
    }

    $('#ficha-cerrar').addEventListener('click', cerrarFicha);
    $('[data-cerrar-ficha]', sheet).addEventListener('click', cerrarFicha);
    $('#ficha-guardar').addEventListener('click', function () {
      var boton = $('#ficha-guardar');
      var activo = alternarGuardado(producto);
      boton.classList.toggle('btn-amarillo', !activo);
      boton.classList.toggle('btn-fantasma', activo);
      boton.innerHTML = '<span class="ico" data-icono="heart"></span>' + (activo ? 'Guardado' : 'Guardar producto');
      Iconos.pintar(boton);
    });
    $('#ficha-alerta').addEventListener('click', function () {
      var valor = Number($('#alerta-objetivo').value);
      if (!valor || valor <= 0) {
        avisar('Escribe un monto objetivo válido.');
        return;
      }
      var objetivo = Math.round(valor * 100);
      if (Cuentas.existeAlerta(estado.alertas, producto.id, objetivo)) {
        avisar('Ya tienes una alerta con ese monto.');
        return;
      }
      estado.snapshots[producto.id] = producto;
      estado.alertas = Cuentas.agregarAlerta(estado.alertas, {
        id: 'a-' + Date.now(),
        productoId: producto.id,
        objetivo: objetivo,
        creada: new Date().toISOString(),
      });
      persistir();
      renderTodo();
      avisar('Alerta creada.');
      cerrarFicha();
    });
    $('#ficha-compartir').addEventListener('click', function () {
      var texto = producto.nombre + ': ' + Util.pesos(mejor.precio) + ' en ' + Datos.TIENDAS[mejor.t].nombre;
      if (W.navigator.share) {
        W.navigator.share({ title: 'Cazaofertas', text: texto }).catch(function () {});
      } else if (W.navigator.clipboard) {
        W.navigator.clipboard.writeText(texto).then(function () {
          avisar('Enlace copiado al portapapeles.');
        });
      } else {
        avisar(texto);
      }
    });
    Array.prototype.forEach.call($('#sheet-panel').querySelectorAll('[data-ir]'), function (boton) {
      boton.addEventListener('click', function () {
        var tienda = boton.dataset.tienda;
        var oferta = Estado.ordenadas(producto).filter(function (o) {
          return o.t === tienda;
        })[0] || mejor;
        irALaPagina(producto, oferta);
      });
    });
  }

  function cerrarFicha() {
    if (!sheet.classList.contains('abierto')) return;
    trampaFicha.cerrar();
    sheet.classList.remove('abierto');
  }

  function manejarTarjetas(evento) {
    var fav = evento.target.closest('[data-fav]');
    if (fav) {
      evento.stopPropagation();
      alternarGuardado(productoPorId(fav.dataset.fav));
      return;
    }
    var tarjeta = evento.target.closest('[data-producto]');
    if (tarjeta) abrirFicha(tarjeta.dataset.producto, evento);
  }

  function manejarTeclasTarjeta(evento) {
    if (evento.key !== 'Enter' && evento.key !== ' ') return;
    var tarjeta = evento.target.closest('[data-producto]');
    if (tarjeta && evento.target === tarjeta) {
      evento.preventDefault();
      abrirFicha(tarjeta.dataset.producto, evento);
    }
  }

  $('#grid-productos').addEventListener('click', manejarTarjetas);
  $('#grid-productos').addEventListener('keydown', manejarTeclasTarjeta);
  $('#lista-favoritos').addEventListener('click', function (evento) {
    var ver = evento.target.closest('[data-ver]');
    if (ver) return abrirFicha(ver.dataset.ver);
    var quitar = evento.target.closest('[data-quitar-fav]');
    if (quitar) {
      estado.favoritos = estado.favoritos.filter(function (id) {
        return id !== quitar.dataset.quitarFav;
      });
      persistir();
      renderTodo();
      avisar('Quitado de favoritos.');
    }
  });
  $('#lista-alertas').addEventListener('click', function (evento) {
    var toggle = evento.target.closest('[data-alerta-toggle]');
    if (toggle) {
      estado.alertas = Cuentas.alternarAlerta(estado.alertas, toggle.dataset.alertaToggle);
      persistir();
      renderAlertas();
      return;
    }
    var borrar = evento.target.closest('[data-alerta-borrar]');
    if (borrar) {
      estado.alertas = Cuentas.eliminarAlerta(estado.alertas, borrar.dataset.alertaBorrar);
      persistir();
      renderAlertas();
      avisar('Alerta eliminada.');
    }
  });

  /* ---------- Navegación ---------- */

  function cambiarVista(nombre) {
    function aplicar() {
      estado.vista = nombre;
      Array.prototype.forEach.call(document.querySelectorAll('.vista'), function (seccion) {
        var activa = seccion.id === 'vista-' + nombre;
        seccion.classList.toggle('activa', activa);
        seccion.hidden = !activa;
      });
      Array.prototype.forEach.call($('#tabbar').querySelectorAll('[data-vista]'), function (tab) {
        tab.classList.toggle('activa', tab.dataset.vista === nombre);
      });
      W.scrollTo(0, 0);
      if (nombre === 'favoritos') renderFavoritos();
      if (nombre === 'alertas') renderAlertas();
      if (nombre === 'perfil') renderPerfil();
    }
    if (document.startViewTransition) {
      document.startViewTransition(aplicar);
    } else {
      aplicar();
    }
  }
  $('#tabbar').addEventListener('click', function (evento) {
    var tab = evento.target.closest('[data-vista]');
    if (!tab) return;
    if (tab.dataset.vista === 'perfil' && !estado.sesion) {
      intencionPendiente = function () {
        cambiarVista('perfil');
      };
      abrirAuth('login');
      return;
    }
    cambiarVista(tab.dataset.vista);
  });
  $('#btn-avatar').addEventListener('click', function () {
    if (estado.sesion) cambiarVista('perfil');
    else abrirAuth('login');
  });

  /* ---------- Guardados ---------- */

  $('#btn-guardados').addEventListener('click', function () {
    cambiarVista('favoritos');
  });

  $('#btn-salir-header').addEventListener('click', cerrarSesionApp);
  $('#btn-activar-avisos').addEventListener('click', async function () {
    if (!Avisos) return;
    var estadoPermiso = await Avisos.pedirPermiso();
    if (estadoPermiso === 'granted') {
      avisar('Avisos activados.');
    } else {
      avisar('Los avisos siguen bloqueados en este navegador.');
    }
    renderAlertas();
  });

  /* ---------- Acceso (Firebase Auth) ---------- */

  var auth = $('#auth');
  var authCard = $('#auth-card');
  authCard.insertAdjacentHTML(
    'beforeend',
    '<div class="auth-pane" id="auth-pane">' +
    '<div class="auth-top"><span class="auth-logo">Caza<span>ofertas</span></span>' +
    '<button class="auth-close" id="auth-cerrar" type="button" aria-label="Cerrar acceso" data-icono="x"></button></div>' +
    '<div class="auth-scroll">' +
    '<h2 class="auth-greeting">Buenas decisiones<br>empiezan aquí.</h2>' +
    '<p class="auth-sub">Tu cuenta es real (Firebase). Tus guardados y alertas se quedan en este dispositivo.</p>' +
    '<div class="auth-tabs"><span class="auth-pill" id="auth-pill"></span>' +
    '<button id="tab-login" class="on" type="button">Iniciar sesión</button><button id="tab-registro" type="button">Crear cuenta</button></div>' +
    '<form class="auth-form" id="form-login" novalidate>' +
    '<label class="campo-auth"><span>Correo</span><input id="login-correo" type="email" autocomplete="email" placeholder="tu@correo.com"></label>' +
    '<label class="campo-auth"><span>Contraseña</span><input id="login-pass" type="password" autocomplete="current-password" placeholder="Tu contraseña"></label>' +
    '<label class="ver-pass"><input type="checkbox" id="ver-login"> Mostrar contraseña</label>' +
    '<p class="auth-err" id="login-err" hidden></p>' +
    '<button class="btn btn-amarillo auth-submit" type="submit">Entrar</button>' +
    '<button class="auth-link" id="btn-olvido" type="button">¿Olvidaste tu contraseña?</button>' +
    '<button class="auth-link" id="ir-registro" type="button">¿No tienes cuenta? Crea una</button>' +
    '</form>' +
    '<form class="auth-form" id="form-registro" hidden novalidate>' +
    '<label class="campo-auth"><span>Nombre</span><input id="reg-nombre" type="text" autocomplete="name" placeholder="Tu nombre"></label>' +
    '<label class="campo-auth"><span>Correo</span><input id="reg-correo" type="email" autocomplete="email" placeholder="tu@correo.com"></label>' +
    '<label class="campo-auth"><span>Contraseña</span><input id="reg-pass" type="password" autocomplete="new-password" minlength="10" maxlength="64" placeholder="Mínimo 10 caracteres"></label>' +
    '<div class="fuerza" id="reg-fuerza" data-nivel="0" aria-hidden="true"><span></span><span></span><span></span><span></span></div>' +
    '<label class="campo-auth"><span>Repite la contraseña</span><input id="reg-pass2" type="password" autocomplete="new-password" minlength="10" maxlength="64" placeholder="Otra vez"></label>' +
    '<label class="ver-pass"><input type="checkbox" id="ver-registro"> Mostrar contraseñas</label>' +
    '<p class="auth-hint">Mínimo 10 caracteres, con mayúscula, minúscula, número y símbolo.</p>' +
    '<p class="auth-err" id="reg-err" hidden></p>' +
    '<button class="btn btn-amarillo auth-submit" type="submit">Crear cuenta</button>' +
    '<button class="auth-link" id="ir-login" type="button">Ya tengo cuenta</button>' +
    '</form>' +
    '<button class="auth-skip" id="auth-omitir" type="button">Seguir sin sesión</button>' +
    '</div></div>'
  );
  Iconos.pintar(authCard);
  var trampaAuth = Producto.crearTrampaFoco($('#auth-pane'), {
    botonCerrar: $('#auth-cerrar'),
    alCerrar: function () {
      document.body.style.overflow = '';
    },
  });

  function modoAuth(modo) {
    var registro = modo === 'registro';
    $('#form-login').hidden = registro;
    $('#form-registro').hidden = !registro;
    $('#tab-login').classList.toggle('on', !registro);
    $('#tab-registro').classList.toggle('on', registro);
    $('#auth-pill').style.transform = registro ? 'translateX(100%)' : '';
    $('#login-err').hidden = true;
    $('#reg-err').hidden = true;
  }

  function abrirAuth(modo) {
    modoAuth(modo);
    auth.classList.add('abierto');
    auth.setAttribute('aria-hidden', 'false');
    document.body.style.overflow = 'hidden';
    trampaAuth.abrir();
  }
  function cerrarAuth() {
    if (!auth.classList.contains('abierto')) return;
    trampaAuth.cerrar();
    auth.classList.remove('abierto');
    auth.setAttribute('aria-hidden', 'true');
    document.body.style.overflow = '';
  }

  function cancelarAuth() {
    intencionPendiente = null;
    cerrarAuth();
  }
  $('#auth-cerrar').addEventListener('click', cancelarAuth);
  auth.querySelector('.auth-bg').addEventListener('click', cancelarAuth);
  $('#auth-omitir').addEventListener('click', cancelarAuth);
  $('#tab-login').addEventListener('click', function () {
    modoAuth('login');
  });
  $('#tab-registro').addEventListener('click', function () {
    modoAuth('registro');
  });
  $('#ir-registro').addEventListener('click', function () {
    modoAuth('registro');
  });
  $('#ir-login').addEventListener('click', function () {
    modoAuth('login');
  });

  function alternarVer(casilla, campos) {
    var mostrar = casilla.checked;
    campos.forEach(function (selector) {
      var campo = $(selector);
      if (campo) campo.type = mostrar ? 'text' : 'password';
    });
  }

  function actualizarFuerza() {
    if (!Auth) return;
    var caja = $('#reg-fuerza');
    if (!caja) return;
    caja.dataset.nivel = String(Auth.fuerzaContrasena($('#reg-pass').value));
  }

  function mostrarError(id, texto) {
    var caja = $(id);
    if (!caja) return;
    caja.textContent = texto;
    caja.hidden = false;
  }

  function limpiarError(id) {
    var caja = $(id);
    if (caja) caja.hidden = true;
  }

  function sesionIniciada(sesion, mensaje) {
    estado.sesion = sesion;
    cerrarAuth();
    renderPerfil();
    renderCuenta();
    avisar(mensaje);
    retomarIntencion();
  }

  $('#ver-login').addEventListener('change', function () {
    alternarVer(this, ['#login-pass']);
  });
  $('#ver-registro').addEventListener('change', function () {
    alternarVer(this, ['#reg-pass', '#reg-pass2']);
  });
  $('#reg-pass').addEventListener('input', actualizarFuerza);

  $('#form-login').addEventListener('submit', async function (evento) {
    evento.preventDefault();
    if (!Auth) {
      mostrarError('#login-err', 'El acceso no está disponible.');
      return;
    }
    var correo = $('#login-correo').value.trim();
    var pass = $('#login-pass').value;
    limpiarError('#login-err');
    var invalido = Auth.validarCorreo(correo) || (!pass ? 'Escribe tu contraseña.' : '');
    if (invalido) {
      mostrarError('#login-err', invalido);
      return;
    }
    var boton = $('#form-login button[type="submit"]');
    boton.disabled = true;
    try {
      var sesion = await Auth.iniciarSesion({ correo: correo, contrasena: pass });
      sesionIniciada(sesion, 'Sesión iniciada.');
    } catch (error) {
      mostrarError('#login-err', Auth.mapearError(error));
    } finally {
      boton.disabled = false;
    }
  });

  $('#form-registro').addEventListener('submit', async function (evento) {
    evento.preventDefault();
    if (!Auth) {
      mostrarError('#reg-err', 'El acceso no está disponible.');
      return;
    }
    var nombre = $('#reg-nombre').value.trim();
    var correo = $('#reg-correo').value.trim();
    var pass = $('#reg-pass').value;
    var pass2 = $('#reg-pass2').value;
    limpiarError('#reg-err');
    var invalido =
      Auth.validarNombre(nombre) || Auth.validarCorreo(correo) || Auth.validarContrasena(pass, { correo: correo, nombre: nombre });
    if (invalido) {
      mostrarError('#reg-err', invalido);
      return;
    }
    if (pass !== pass2) {
      mostrarError('#reg-err', 'Las contraseñas no coinciden.');
      return;
    }
    var boton = $('#form-registro button[type="submit"]');
    boton.disabled = true;
    try {
      var sesion = await Auth.registrar({ nombre: nombre, correo: correo, contrasena: pass });
      sesionIniciada(sesion, 'Cuenta creada. Revisa tu correo para verificarla.');
    } catch (error) {
      mostrarError('#reg-err', Auth.mapearError(error));
    } finally {
      boton.disabled = false;
    }
  });

  $('#btn-olvido').addEventListener('click', async function () {
    var correo = $('#login-correo').value.trim();
    if (!Auth) return;
    var invalido = Auth.validarCorreo(correo);
    if (invalido) {
      mostrarError('#login-err', 'Escribe tu correo para enviarte el enlace.');
      return;
    }
    try {
      await Auth.recuperarContrasena(correo);
      mostrarError('#login-err', 'Si el correo existe, te enviamos un enlace para restablecerla.');
      $('#login-err').hidden = false;
    } catch (error) {
      // No revelar si el correo existe: mismo mensaje para todos los casos.
      if (error && (error.codigo === 'EMAIL_NOT_FOUND' || error.codigo === 'INVALID_EMAIL')) {
        mostrarError('#login-err', 'Si el correo existe, te enviamos un enlace para restablecerla.');
      } else {
        mostrarError('#login-err', Auth.mapearError(error));
      }
    }
  });

  Navegacion.crearEscape({
    ficha: {
      estaAbierta: function () {
        return sheet.classList.contains('abierto');
      },
      cerrar: cerrarFicha,
    },
    login: {
      estaAbierta: function () {
        return auth.classList.contains('abierto');
      },
      cerrar: cancelarAuth,
    },
  });

  renderTodo();
  renderInicio();
  cargarOfertasReales();
  restaurarSesion();
})();
