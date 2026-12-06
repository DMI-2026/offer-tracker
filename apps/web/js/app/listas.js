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
        App.abrirAuth('login');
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
      '<div class="caja"><strong>' + R.catalogoActivo.length + '</strong><span>Productos</span></div></div>' +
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
      // String(): la sesión viene de localStorage y podría traer otro tipo.
      var nombre = String(estado.sesion.nombre || estado.sesion.correo || '').split('@')[0];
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

  $('#lista-favoritos').addEventListener('click', function (evento) {
    var ver = evento.target.closest('[data-ver]');
    if (ver) return App.abrirFicha(ver.dataset.ver);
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
      var idAlerta = borrar.dataset.alertaBorrar;
      var eliminada = estado.alertas.filter(function (a) { return a.id === idAlerta; })[0];
      estado.alertas = Cuentas.eliminarAlerta(estado.alertas, idAlerta);
      if (eliminada && !estado.alertas.some(function (a) { return a.productoId === eliminada.productoId; })) {
        var producto = productoPorId(eliminada.productoId);
        if (!producto || !Cuentas.esFavorito(estado.favoritos, producto.id)) {
          delete estado.snapshots[eliminada.productoId];
        }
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
