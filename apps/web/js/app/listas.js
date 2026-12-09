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

/* ---------- Búsqueda ---------- */

  var inputBusqueda = $('#input-busqueda');
  var btnLimpiar = $('#btn-limpiar');
  var temporizadorBusqueda;

  function renderFavoritos() {
    var productos = estado.favoritos.map(productoPorId).filter(Boolean);
    $('#conteo-favoritos').textContent = Util.plural(productos.length, 'guardado');
    $('#lista-favoritos').innerHTML = productos.length
      ? productos.map(function (producto) {
          return '<div class="fila"><img src="' + esc(producto.img) + '" alt="" loading="lazy">' +
            '<div class="fila-info"><h4>' + esc(producto.nombre) + '</h4><p>' + esc(producto.marca) + '</p>' +
            '<span class="precio">' + esc(Util.pesos(Estado.precioMin(producto))) + '</span></div>' +
            '<div class="fila-acciones"><button class="icono-mini" type="button" data-ver="' + esc(producto.id) + '" aria-label="Ver ficha" data-icono="flecha"></button>' +
            '<button class="icono-mini" type="button" data-quitar-fav="' + esc(producto.id) + '" aria-label="Quitar de Guardados" data-icono="x"></button></div></div>';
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
      // Solo con el precio de las ofertas de hoy, nunca con la copia guardada.
      var producto = App.productoActual(alerta.productoId);
      if (!producto) return;
      var precio = Estado.precioMin(producto);
      if (precio > alerta.objetivo) return;
      // Se marca antes de mostrar para no repetir el aviso en cada repintado;
      // si el navegador no pudo mostrarlo, se vuelve a intentar después.
      alerta.notificada = true;
      cambio = true;
      Promise.resolve(Avisos.mostrar(
        'Precio alcanzado',
        producto.nombre + ' ya está en ' + Util.pesos(precio) + ' (objetivo ' + Util.pesos(alerta.objetivo) + ').',
        alerta.id
      )).then(function (enviado) {
        if (enviado) return;
        alerta.notificada = false;
        persistir();
      });
    });
    if (cambio) persistir();
  }

  function filaAlerta(alerta) {
    var actual = App.productoActual(alerta.productoId);
    var producto = actual || productoPorId(alerta.productoId);
    var alcanzado = !!actual && Estado.precioMin(actual) <= alerta.objetivo;
    var etiqueta = !actual
      ? 'No está en las ofertas de hoy'
      : alcanzado ? 'Precio alcanzado' : alerta.activa ? 'Activa' : 'Pausada';
    return '<div class="fila">' + (producto && producto.img ? '<img src="' + esc(producto.img) + '" alt="" loading="lazy">' : '') +
      '<div class="fila-info"><h4>' + esc(producto ? producto.nombre : 'Oferta guardada') + '</h4><p>Precio objetivo ' + esc(Util.pesos(alerta.objetivo)) + '</p>' +
      '<span class="etiqueta' + (alcanzado ? ' alcanzado' : '') + '">' + esc(etiqueta) + '</span></div>' +
      '<div class="fila-acciones"><button class="interruptor' + (alerta.activa ? ' activo' : '') + '" type="button" data-alerta-toggle="' + esc(alerta.id) + '" aria-label="Activar o pausar alerta" aria-pressed="' + !!alerta.activa + '"></button>' +
      '<button class="icono-mini" type="button" data-alerta-borrar="' + esc(alerta.id) + '" aria-label="Borrar alerta" data-icono="x"></button></div></div>';
  }

  function renderAlertas() {
    $('#conteo-alertas').textContent = Util.plural(estado.alertas.length, 'alerta');
    var aviso = $('#aviso-avisos');
    if (aviso) {
      var permisoAvisos = Avisos && Avisos.soportadas() ? Avisos.permiso() : 'no-soportado';
      var mostrarAviso = estado.alertas.length > 0 && permisoAvisos !== 'granted' && permisoAvisos !== 'no-soportado';
      aviso.hidden = !mostrarAviso;
      var textoAviso = aviso.querySelector('p');
      if (textoAviso) {
        textoAviso.textContent =
          permisoAvisos === 'denied'
            ? 'Los avisos están bloqueados en este navegador. Habilítalos en los ajustes del sitio para verlos aquí.'
            : 'Activa los avisos del navegador para verlos aquí cuando una oferta de hoy llegue a tu precio objetivo mientras la página está abierta.';
      }
      var botonAviso = $('#btn-activar-avisos');
      if (botonAviso) botonAviso.hidden = permisoAvisos === 'denied';
    }
    $('#lista-alertas').innerHTML = estado.alertas.length
      ? estado.alertas.map(filaAlerta).join('')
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
        '<div class="perfil-form"><h3>Iniciar sesión</h3>' +
        '<p>Usa la misma cuenta que en la app de Cazaofertas. En la web, tus guardados y alertas se quedan en este navegador; ' +
        'las alertas con aviso al celular se crean en la app Android.</p>' +
        '<button class="btn btn-amarillo btn-bloque" id="btn-entrar" type="button">Iniciar sesión</button></div>';
      $('#btn-entrar').addEventListener('click', function () {
        App.abrirAuth('login');
      });
      if (App.renderAjustes) App.renderAjustes(contenedor);
      return;
    }
    var verificado = !!estado.sesion.verificado;
    contenedor.innerHTML =
      '<div class="perfil-tarjeta"><div class="perfil-avatar" data-icono="user"></div>' +
      '<h3>' + esc(estado.sesion.nombre || estado.sesion.correo) + '</h3>' +
      '<p>' + esc(estado.sesion.correo) + '</p>' +
      '<span class="etiqueta' + (verificado ? ' alcanzado' : '') + '">' + (verificado ? 'Correo verificado' : 'Correo sin verificar') + '</span></div>' +
      '<div class="perfil-stats"><div class="caja"><strong>' + estado.favoritos.length + '</strong><span>Guardados</span></div>' +
      '<div class="caja"><strong>' + estado.alertas.length + '</strong><span>Alertas</span></div></div>' +
      (verificado ? '' : '<button class="btn btn-fantasma btn-bloque" id="btn-verificar" type="button">Reenviar correo de verificación</button>') +
      '<div class="bloque-opciones">' +
      '<div class="opcion"><span class="op-ico" data-icono="privacidad"></span><span class="op-txt"><b>Privacidad</b><small>Es la misma cuenta de la app. Los guardados y alertas de la web viven solo en este navegador; las alertas con aviso al celular se crean en la app Android.</small></span></div>' +
      '<button class="opcion" id="btn-salir" type="button"><span class="op-ico" data-icono="salir"></span><span class="op-txt"><b>Cerrar sesión</b><small>Vuelve a la vista pública.</small></span><span class="ico" data-icono="flecha"></span></button>' +
      '</div>';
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
    if (App.renderAjustes) App.renderAjustes(contenedor);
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
      if (App.cargarFavoritosNube) App.cargarFavoritosNube();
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
      // String(): la sesión viene de localStorage y podría traer otro tipo.
      var nombre = String(estado.sesion.nombre || estado.sesion.correo || '').split('@')[0];
      etiqueta.textContent = nombre.charAt(0).toUpperCase() + nombre.slice(1);
    } else {
      etiqueta.textContent = 'Iniciar sesión';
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

  $('#lista-favoritos').addEventListener('click', function (evento) {
    var ver = evento.target.closest('[data-ver]');
    if (ver) return App.abrirFicha(ver.dataset.ver);
    var quitar = evento.target.closest('[data-quitar-fav]');
    if (quitar) App.quitarGuardado(quitar.dataset.quitarFav);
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
      var idAlerta = borrar.dataset.alertaBorrar;
      var eliminada = estado.alertas.filter(function (a) { return a.id === idAlerta; })[0];
      estado.alertas = Cuentas.eliminarAlerta(estado.alertas, idAlerta);
      if (eliminada && !estado.alertas.some(function (a) { return a.productoId === eliminada.productoId; }) &&
          !Cuentas.esFavorito(estado.favoritos, eliminada.productoId)) {
        delete estado.snapshots[eliminada.productoId];
      }
      persistir();
      renderAlertas();
      avisar('Alerta eliminada.');
    }
  });

  
  function cambiarVista(nombre) {
    function aplicar() {
      estado.vista = nombre;
      Array.prototype.forEach.call(document.querySelectorAll('.vista'), function (seccion) {
        var activa = seccion.id === 'vista-' + nombre;
        seccion.classList.toggle('activa', activa);
        seccion.hidden = !activa;
      });
      Array.prototype.forEach.call($('#tabbar').querySelectorAll('[data-vista]'), function (tab) {
        var activa = tab.dataset.vista === nombre;
        tab.classList.toggle('activa', activa);
        tab.setAttribute('aria-selected', activa ? 'true' : 'false');
        tab.tabIndex = activa ? 0 : -1;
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
  App.renderFavoritos = renderFavoritos; App.revisarAvisos = revisarAvisos;
  App.renderAlertas = renderAlertas; App.renderPerfil = renderPerfil;
  App.renderCuenta = renderCuenta; App.renderTodo = renderTodo;
  App.restaurarSesion = restaurarSesion; App.cerrarSesionApp = cerrarSesionApp;
  App.cambiarVista = cambiarVista;
})(window.CazaApp);
