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
    var permiso = estadoAvisos();
    var activos = estado.avisos !== false;
    var reportes = estado.reportes || [];
    var pendientes = reportes.filter(function (r) { return r.pendiente; }).length;
    var conSesion = !!estado.sesion;

    var caja = document.createElement('div');
    caja.className = 'bloque-opciones';
    caja.innerHTML =
      '<div class="seccion-cab" style="padding:18px 0 6px"><h2>Ajustes y privacidad</h2></div>' +

      fila('camara', 'Cámara y galería',
        Cap && Cap.foto.disponible()
          ? 'Se piden solo al reportar un precio. La foto se reduce antes de guardarse.'
          : 'Este navegador no permite fotos; puedes reportar sin foto.',
        '') +

      fila('ubicacion', 'Ubicación',
        Cap && Cap.ubicacion.disponible()
          ? 'Se pide solo al tocar «Usar mi ubicación». Si la niegas, eliges una zona.'
          : 'Este dispositivo no comparte ubicación; usa la zona de la lista.',
        '') +

      fila('alerta', 'Avisos de precio',
        textoAvisos(permiso),
        '<button class="interruptor' + (activos && permiso === 'granted' ? ' activo' : '') +
        '" id="ajuste-avisos" type="button" aria-label="Activar o desactivar avisos" aria-pressed="' +
        (activos && permiso === 'granted') + '"></button>') +

      fila('reporte', 'Mis reportes',
        reportes.length
          ? reportes.length + ' guardados' + (pendientes ? ' · ' + pendientes + ' sin subir' : '')
          : 'Aún no reportas precios. Se hace desde la ficha de un producto.',
        pendientes && conSesion
          ? '<button class="btn btn-fantasma btn-sm" id="ajuste-sincronizar" type="button">Subir ' + pendientes + '</button>'
          : '') +

      fila('privacidad', 'Inventario de datos',
        'Correo y nombre para tu cuenta; foto, zona y precio solo en tu reporte; nada de anuncios ni rastreo.',
        '') +

      '<div class="opcion"><span class="op-ico" data-icono="documento"></span>' +
      '<span class="op-txt"><b>Aviso de privacidad</b><small>Simplificado y con la fuente de las ofertas.</small></span>' +
      '<a class="btn btn-fantasma btn-sm" href="legal.html">Ver</a></div>';

    contenedor.appendChild(caja);
    App.Iconos.pintar(caja);

    var interruptor = $('#ajuste-avisos', caja);
    if (interruptor) {
      interruptor.addEventListener('click', async function () {
        if (!Avisos || !Avisos.soportadas()) {
          avisar('Este navegador no muestra avisos.');
          return;
        }
        var actual = estadoAvisos();
        if (actual !== 'granted') {
          actual = await Avisos.pedirPermiso();
        }
        estado.avisos = actual === 'granted' ? !estado.avisos : false;
        if (estado.avisos === false) {
          estado.avisos = false;
        }
        persistir();
        App.renderPerfil();
        avisar(estado.avisos ? 'Avisos activados.' : 'Avisos desactivados.');
      });
    }

    var sincronizar = $('#ajuste-sincronizar', caja);
    if (sincronizar) {
      sincronizar.addEventListener('click', async function () {
        sincronizar.disabled = true;
        sincronizar.textContent = 'Subiendo…';
        var subidos = await App.sincronizarReportes();
        avisar(subidos ? subidos + ' reportes subidos.' : 'No se pudo subir; revisa tu correo verificado.');
        App.renderPerfil();
      });
    }
  }

  App.renderAjustes = renderAjustes;
  App.nubeDisponible = function () {
    return !!(Nube && Nube.disponible());
  };
})(window.CazaApp);
