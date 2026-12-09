/* Reportar precio (P1 + P2 + F2).
 *
 * Desde la ficha de un producto el usuario toma una foto, marca la zona (o usa
 * su ubicación) y anota el precio que vio en la tienda. El reporte se guarda en
 * Firestore (reportes/{id}, solo el dueño lo ve) y, si no hay sesión o red,
 * queda en el teléfono para sincronizarlo después.
 */
(function (App) {
  'use strict';
  var $ = App.$, esc = App.esc, avisar = App.avisar, persistir = App.persistir;
  var estado = App.estado, Util = App.Util, Estado = App.Estado;
  var Cap = window.CazaCapacidades, Nube = window.CazaNube;

  var fotoActual = null;

  function nuevoId() {
    return 'r' + Date.now().toString(36) + Math.random().toString(36).slice(2, 7);
  }

  function hoyIso() {
    return new Date().toISOString();
  }

  function abrirReporte(producto) {
    if (!producto) return;
    var mejor = Estado.mejor(producto);
    fotoActual = null;
    var panel = document.createElement('div');
    panel.className = 'sheet abierto';
    panel.id = 'sheet-reporte';
    panel.innerHTML =
      '<div class="sheet-fondo" data-cerrar-reporte></div>' +
      '<div class="sheet-panel" role="dialog" aria-modal="true" aria-label="Reportar precio">' +
      '<div class="sheet-cuerpo">' +
      '<div class="sheet-fila"><div class="chips-mini"><span>Reportar precio</span></div>' +
      '<button class="sheet-cerrar" id="reporte-cerrar" type="button" aria-label="Cerrar" data-icono="x"></button></div>' +
      '<h2>' + esc(producto.nombre) + '</h2>' +
      '<p class="sheet-desc">Cuéntanos cuánto lo viste. La foto y la ubicación solo se usan en este reporte.</p>' +

      '<div class="bloque"><h3>Precio que viste</h3>' +
      '<div class="alerta-linea"><input id="reporte-precio" type="number" min="1" step="1" ' +
      'placeholder="Precio en pesos" value="' + Math.round(mejor.precio / 100) + '">' +
      '<input id="reporte-tienda" type="text" maxlength="80" placeholder="Tienda" value="' +
      esc((App.Datos.TIENDAS[mejor.t] && App.Datos.TIENDAS[mejor.t].nombre) || '') + '"></div></div>' +

      '<div class="bloque"><h3>Foto del producto (opcional)</h3>' +
      '<p class="nota" id="reporte-foto-nota">Se reduce en tu teléfono antes de guardarla.</p>' +
      '<div class="reporte-foto" id="reporte-foto-caja"></div>' +
      '<div class="sheet-botones" style="margin-top:10px">' +
      '<button class="btn btn-fantasma btn-sm" id="reporte-camara" type="button">Tomar foto</button>' +
      '<button class="btn btn-fantasma btn-sm" id="reporte-galeria" type="button">Elegir de galería</button>' +
      '</div></div>' +

      '<div class="bloque"><h3>Zona</h3>' +
      '<p class="nota">Usa tu ubicación solo si quieres; si no, elige la zona.</p>' +
      '<div class="alerta-linea">' +
      '<select id="reporte-zona">' +
      (Cap ? Cap.zonas.map(function (z) { return '<option>' + esc(z) + '</option>'; }).join('') : '') +
      '</select>' +
      '<button class="btn btn-fantasma btn-sm" id="reporte-ubicacion" type="button">Usar mi ubicación</button>' +
      '</div><p class="nota" id="reporte-ubicacion-nota"></p></div>' +

      '<div class="bloque"><h3>Descripción (opcional)</h3>' +
      '<textarea id="reporte-desc" maxlength="500" rows="2" placeholder="Ej. Estaba en oferta en la caja"></textarea></div>' +

      '<p class="auth-err" id="reporte-err" hidden></p>' +
      '<div class="sheet-pie">' +
      '<button class="btn btn-amarillo btn-bloque" id="reporte-guardar" type="button">Guardar reporte</button>' +
      '</div></div></div>';
    document.body.appendChild(panel);
    App.Iconos.pintar(panel);
    document.body.style.overflow = 'hidden';

    function cerrar() {
      if (panel.parentElement) panel.parentElement.removeChild(panel);
      document.body.style.overflow = '';
    }
    $('#reporte-cerrar', panel).addEventListener('click', cerrar);
    panel.querySelector('[data-cerrar-reporte]').addEventListener('click', cerrar);

    function pintarFoto() {
      var caja = $('#reporte-foto-caja', panel);
      if (!fotoActual) {
        caja.innerHTML = '<span class="reporte-foto-vacia" data-icono="camara"></span>';
        App.Iconos.pintar(caja);
        return;
      }
      caja.innerHTML = '<img src="' + fotoActual.dataUrl + '" alt="Foto del reporte">' +
        '<span class="reporte-foto-dato">' + fotoActual.ancho + '×' + fotoActual.alto +
        ' · ' + Math.round(fotoActual.bytes / 1024) + ' KB</span>';
    }
    pintarFoto();

    async function elegir(camara) {
      try {
        fotoActual = await Cap.foto.elegir({ camara: camara });
        pintarFoto();
      } catch (error) {
        avisar(error.message || 'No se pudo usar la foto.');
      }
    }
    $('#reporte-camara', panel).addEventListener('click', function () { elegir(true); });
    $('#reporte-galeria', panel).addEventListener('click', function () { elegir(false); });

    var coords = null;
    $('#reporte-ubicacion', panel).addEventListener('click', async function () {
      var nota = $('#reporte-ubicacion-nota', panel);
      nota.textContent = 'Buscando tu ubicación…';
      try {
        coords = await Cap.ubicacion.obtener();
        nota.textContent = 'Ubicación lista (' + coords.latitud + ', ' + coords.longitud + ').';
      } catch (error) {
        coords = null;
        nota.textContent = error.message;
      }
    });

    $('#reporte-guardar', panel).addEventListener('click', async function () {
      var boton = $('#reporte-guardar', panel);
      var errorCaja = $('#reporte-err', panel);
      var pesos = Number($('#reporte-precio', panel).value);
      var tienda = String($('#reporte-tienda', panel).value || '').trim();
      var zona = String($('#reporte-zona', panel).value || '').trim();
      var descripcion = String($('#reporte-desc', panel).value || '').trim();
      errorCaja.hidden = true;
      if (!pesos || pesos < 1) {
        errorCaja.textContent = 'Escribe el precio que viste.';
        errorCaja.hidden = false;
        return;
      }
      if (tienda.length < 2) {
        errorCaja.textContent = 'Escribe el nombre de la tienda.';
        errorCaja.hidden = false;
        return;
      }
      var reporte = {
        id: nuevoId(),
        producto: producto.nombre.slice(0, 120),
        tienda: tienda.slice(0, 80),
        precio_centavos: Math.round(pesos * 100),
        descripcion: descripcion.slice(0, 500),
        zona: (zona || 'Sin zona').slice(0, 80),
        creado: hoyIso(),
        pendiente: false,
      };
      if (coords) {
        reporte.latitud = coords.latitud;
        reporte.longitud = coords.longitud;
      }
      boton.disabled = true;
      boton.textContent = 'Guardando…';

      if (!estado.sesion) {
        estado.reportes = [reporte].concat(estado.reportes || []);
        persistir();
        boton.disabled = false;
        boton.textContent = 'Guardar reporte';
        avisar('Reporte guardado en este teléfono. Inicia sesión para subirlo a la nube.');
        cerrar();
        return;
      }
      reporte.pendiente = true;
      var guardado = await Nube.guardar('reportes', reporte.id, {
        producto: reporte.producto,
        tienda: reporte.tienda,
        precio_centavos: reporte.precio_centavos,
        descripcion: reporte.descripcion,
        zona: reporte.zona,
        latitud: reporte.latitud === undefined ? null : reporte.latitud,
        longitud: reporte.longitud === undefined ? null : reporte.longitud,
        creado: reporte.creado,
      });
      if (guardado) {
        reporte.pendiente = false;
      }
      estado.reportes = [reporte].concat(estado.reportes || []);
      persistir();
      boton.disabled = false;
      boton.textContent = 'Guardar reporte';
      if (guardado) {
        avisar('Reporte guardado en la nube.');
        cerrar();
      } else {
        avisar('No se pudo subir (revisa tu correo verificado y la conexión). Quedó guardado en el teléfono.');
        cerrar();
      }
    });
  }

  /** Sube los reportes que quedaron pendientes. Devuelve cuántos subieron. */
  async function sincronizar() {
    var pendientes = (estado.reportes || []).filter(function (r) { return r.pendiente; });
    if (!pendientes.length) return 0;
    var subidos = 0;
    for (var i = 0; i < pendientes.length; i++) {
      var r = pendientes[i];
      var ok = await Nube.guardar('reportes', r.id, {
        producto: r.producto,
        tienda: r.tienda,
        precio_centavos: r.precio_centavos,
        descripcion: r.descripcion,
        zona: r.zona,
        latitud: r.latitud === undefined ? null : r.latitud,
        longitud: r.longitud === undefined ? null : r.longitud,
        creado: r.creado,
      });
      if (ok) {
        r.pendiente = false;
        subidos++;
      }
    }
    persistir();
    return subidos;
  }

  App.abrirReporte = abrirReporte;
  App.sincronizarReportes = sincronizar;
})(window.CazaApp);
