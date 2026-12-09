(function (App) {
  'use strict';
  var $ = App.$, avisar = App.avisar, Avisos = App.Avisos, Navegacion = App.Navegacion;
  var estado = App.estado;

  // Íconos fijos de index.html (buscador, barra lateral, encabezado). Las
  // vistas pintan los suyos al dibujarse.
  App.Iconos.pintar();

  Navegacion.crearTabsTeclado($('#tabbar'));
  $('#tabbar').addEventListener('click', function (evento) {
    var tab = evento.target.closest('[data-vista]');
    if (!tab) return;
    if (tab.dataset.vista === 'perfil' && !estado.sesion) {
      App.intencion.pendiente = function () {
        App.cambiarVista('perfil');
      };
      App.abrirAuth('login');
      return;
    }
    App.cambiarVista(tab.dataset.vista);
  });
  $('#btn-avatar').addEventListener('click', function () {
    if (estado.sesion) App.cambiarVista('perfil');
    else App.abrirAuth('login');
  });

  /* ---------- Guardados ---------- */

  $('#btn-guardados').addEventListener('click', function () {
    App.cambiarVista('favoritos');
  });

  $('#btn-salir-header').addEventListener('click', App.cerrarSesionApp);
  var btnAvisos = $('#btn-activar-avisos');
  if (btnAvisos) btnAvisos.addEventListener('click', async function () {
    if (!Avisos) return;
    var estadoPermiso = await Avisos.pedirPermiso();
    if (estadoPermiso === 'granted') {
      avisar('Avisos activados.');
    } else {
      avisar('Los avisos siguen bloqueados en este navegador.');
    }
    App.renderAlertas();
  });

  
  Navegacion.crearEscape({
    ficha: { estaAbierta: App.fichaAbierta, cerrar: App.cerrarFicha },
    login: { estaAbierta: App.authAbierta, cerrar: App.cancelarAuth },
  });

  /* ---------- Sin conexión (F7) ---------- */
  var franja = $('#sin-red');
  function pintarRed() {
    // navigator.onLine no existe en todos los entornos (pruebas/SSR): se
    // asume en línea salvo que el navegador diga lo contrario.
    var enLinea = typeof navigator === 'undefined' || navigator.onLine !== false;
    if (franja) franja.hidden = enLinea;
  }
  function reintentar() {
    pintarRed();
    App.renderTodo();
    App.renderInicio();
    App.cargarOfertasReales();
  }
  if (typeof window !== 'undefined' && window.addEventListener) {
    window.addEventListener('online', reintentar);
    window.addEventListener('offline', pintarRed);
  }
  pintarRed();
  var btnReintentar = $('#btn-reintentar');
  if (btnReintentar) btnReintentar.addEventListener('click', reintentar);

  /* ---------- Lector de códigos (O2) ---------- */
  var btnQr = $('#btn-qr');
  if (btnQr) {
    btnQr.addEventListener('click', async function () {
      if (!App.Capacidades || !App.Capacidades.qr) {
        avisar('Este navegador no puede leer códigos.');
        return;
      }
      try {
        var codigo = await App.Capacidades.qr.escanear();
        var campo = $('#input-busqueda');
        campo.value = codigo;
        App.estado.consulta = codigo;
        App.renderInicio();
        avisar('Código leído: ' + codigo);
      } catch (error) {
        avisar(error.message || 'No se pudo leer el código.');
      }
    });
  }

  App.renderTodo();
  App.renderInicio();
  App.cargarOfertasReales();
  App.restaurarSesion();
})(window.CazaApp);
