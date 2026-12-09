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
      '<button class="accion-pill" id="ficha-reportar" type="button"><span class="ico" data-icono="camara"></span>Reportar precio</button>' +
      '<button class="accion-pill" id="ficha-whatsapp" type="button"><span class="ico" data-icono="mensaje"></span>WhatsApp</button>' +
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
      '<p>La web compara tu objetivo con las ofertas de hoy mientras esta página está abierta y, si lo alcanza, te muestra un aviso del navegador.</p>' +
      '<div class="alerta-linea">' +
      '<input id="alerta-objetivo" type="number" min="1" max="100000000" step="0.01" inputmode="decimal" placeholder="Precio objetivo" aria-label="Precio objetivo en pesos">' +
      '<button class="btn btn-amarillo" id="ficha-alerta" type="button">Crear alerta</button>' +
      '</div>' +
      '<p class="nota">Se guarda solo en este navegador. Los avisos al celular son de la app Android.</p></div></div>';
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

    $('#ficha-reportar').addEventListener('click', function () {
      App.abrirReporte(producto);
    });
    $('#ficha-whatsapp').addEventListener('click', function () {
      var enlace = App.enlaceDeProducto(producto);
      if (App.Capacidades && App.Capacidades.contacto) {
        App.Capacidades.contacto.whatsapp(producto.nombre + ' · ' + Util.pesos(Estado.precioMin(producto)) + '\n' + enlace);
      } else {
        window.open('https://wa.me/?text=' + encodeURIComponent(producto.nombre + ' ' + enlace), '_blank', 'noopener');
      }
    });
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
    $('#ficha-alerta').addEventListener('click', async function () {
      // El permiso de avisos se pide justo aquí, como en el teléfono: aparece
      // el diálogo del navegador, no un botón aparte.
      if (Avisos && Avisos.soportadas && Avisos.soportadas() && Avisos.permiso() === 'default') {
        await Avisos.pedirPermiso();
      }
      var objetivo = Validacion.precioCentavosDesdeInput($('#alerta-objetivo').value);
      if (objetivo == null) {
        avisar('Escribe un monto objetivo válido.');
        return;
      }
      if (Cuentas.existeAlerta(estado.alertas, producto.id, objetivo)) {
        avisar('Ya tienes una alerta con ese monto.');
        return;
      }
      if (!Cuentas.puedeAgregarAlerta(estado.alertas)) {
        avisar('Máximo 100 alertas guardadas.');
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
      App.renderTodo();
      avisar('Alerta creada en este navegador.');
      cerrarFicha();
    });
    $('#ficha-compartir').addEventListener('click', function () {
      var texto = producto.nombre + ': ' + Util.pesos(mejor.precio) + ' en ' + Datos.TIENDAS[mejor.t].nombre;
      // Enlace https de la oferta; si no tiene, el de la web.
      var url = enlaceDeProducto(producto, mejor) || String(W.location.href).split('#')[0];
      if (W.navigator.share) {
        W.navigator.share({ title: 'Cazaofertas', text: texto, url: url }).catch(function () {});
      } else if (W.navigator.clipboard) {
        W.navigator.clipboard.writeText(texto + ' ' + url).then(function () {
          avisar('Enlace copiado al portapapeles.');
        }, function () {
          avisar(url);
        });
      } else {
        avisar(url);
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
  App.abrirFicha = abrirFicha; App.cerrarFicha = cerrarFicha;
  App.manejarTarjetas = manejarTarjetas; App.manejarTeclasTarjeta = manejarTeclasTarjeta;
  App.fichaAbierta = function () { return sheet.classList.contains('abierto'); };
})(window.CazaApp);
