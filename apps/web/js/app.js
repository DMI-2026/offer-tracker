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
  $('#btn-activar-avisos').addEventListener('click', async function () {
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

  App.renderTodo();
  App.renderInicio();
  App.cargarOfertasReales();
  App.restaurarSesion();
})(window.CazaApp);
