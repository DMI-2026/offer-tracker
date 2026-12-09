/* Ajustes y privacidad (F4 + S6 + P3).
 *
 * Una sola tarjeta dentro de Cuenta con: estado de cada permiso, interruptor de
 * avisos, inventario de datos, reportes guardados y el enlace al aviso legal.
 */
(function (App) {
  'use strict';
  var $ = App.$, esc = App.esc, avisar = App.avisar, persistir = App.persistir;
  var estado = App.estado, Avisos = App.Avisos;
  var Cap = window.CazaCapacidades, Nube = window.CazaNube;

  function fila(icono, titulo, detalle, accion) {
    return (
      '<div class="opcion">' +
      '<span class="op-ico" data-icono="' + esc(icono) + '"></span>' +
      '<span class="op-txt"><b>' + esc(titulo) + '</b><small>' + esc(detalle) + '</small></span>' +
      (accion || '') +
      '</div>'
    );
  }

  function estadoAvisos() {
    if (!Avisos || !Avisos.soportadas || !Avisos.soportadas()) return 'no-soportado';
    return Avisos.permiso();
  }

  function textoAvisos(permiso) {
    if (permiso === 'granted') return 'Activados en este navegador.';
    if (permiso === 'denied') return 'Bloqueados. Habilítalos en los ajustes del sitio.';
    if (permiso === 'no-soportado') return 'Este navegador no muestra avisos.';
    return 'Aún no los has activado.';
  }

  function renderAjustes(contenedor) {
    if (!contenedor) return;
    var reportes = estado.reportes || [];
    var pendientes = reportes.filter(function (r) { return r.pendiente; }).length;
    var conSesion = !!estado.sesion;

    var caja = document.createElement('div');
    caja.className = 'bloque-opciones';
    caja.innerHTML =
      '<div class="seccion-cab" style="padding:18px 0 6px"><h2>Ajustes y privacidad</h2></div>' +

      fila('privacidad', 'Permisos',
        'La app los pide en el momento en que los usas: cámara al reportar, ubicación al reportar y avisos al crear una alerta.',
        '') +

      fila('reporte', 'Mis reportes',
        reportes.length
          ? reportes.length + ' guardados' + (pendientes ? ' · ' + pendientes + ' sin subir' : '')
          : 'Aún no reportas precios. Se hace desde la ficha de un producto.',
        pendientes && conSesion
          ? '<button class="btn btn-fantasma btn-sm" id="ajuste-sincronizar" type="button">Subir ' + pendientes + '</button>'
          : '') +
      (App.htmlListaReportes ? App.htmlListaReportes() : '') +

      fila('privacidad', 'Inventario de datos',
        'Correo y nombre para tu cuenta; foto, zona y precio solo en tu reporte (con sesión, la foto reducida se guarda en tu nube y solo tú la ves); nada de anuncios ni rastreo.',
        '') +

      '<div class="opcion"><span class="op-ico" data-icono="documento"></span>' +
      '<span class="op-txt"><b>Aviso de privacidad</b><small>Simplificado y con la fuente de las ofertas.</small></span>' +
      '<a class="btn btn-fantasma btn-sm" href="legal.html">Ver</a></div>';

    contenedor.appendChild(caja);
    App.Iconos.pintar(caja);
    if (App.engancharListaReportes) App.engancharListaReportes(caja, App.renderPerfil);

    var sincronizar = $('#ajuste-sincronizar', caja);
    if (sincronizar) {
      sincronizar.addEventListener('click', async function () {
        sincronizar.disabled = true;
        sincronizar.textContent = 'Subiendo…';
        var subidos = await App.sincronizarReportes();
        var sync = App.estadoSync || {};
        var texto = subidos ? subidos + (subidos === 1 ? ' reporte subido.' : ' reportes subidos.') : 'No se pudo subir; revisa tu correo verificado.';
        if (sync.lleno) texto = 'Llegaste al máximo de 100 reportes; borra alguno.';
        else if (sync.fotosFallidas) texto += ' Algunas fotos no se pudieron subir.';
        avisar(texto);
        App.renderPerfil();
      });
    }
  }

  App.renderAjustes = renderAjustes;
  App.nubeDisponible = function () {
    return !!(Nube && Nube.disponible());
  };
})(window.CazaApp);
