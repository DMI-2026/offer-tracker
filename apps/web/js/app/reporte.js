/* Reportar precio (P1 + P2 + F2).
 *
 * Desde la ficha de un producto el usuario toma una foto, marca la zona (o usa
 * su ubicación) y anota el precio que vio en la tienda. El reporte se guarda en
 * Firestore (reportes/{id}, solo el dueño lo ve) y, si no hay sesión o red,
 * queda en este navegador para sincronizarlo después.
 *
 * #116: con sesión el id es una ranura {uid}_N (N de 0 a 99, tope de 100
 * reportes por usuario, como exigen las reglas de Firestore). La foto, ya
 * reducida (JPEG de máximo 300 000 bytes), va en fotos/{id} con exactamente
 * uid, datos (base64 sin prefijo), tipo y creado; el reporte lleva
 * con_foto: true. Se crea primero el reporte y luego la foto.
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

  var MAX_RANURAS = 100;
  var MAX_BASE64 = 450000;
  var BASE64 = /^[A-Za-z0-9+\/]+={0,2}$/;
  var MSG_LLENO = 'Llegaste al máximo de 100 reportes; borra alguno.';
  var MSG_FOTO_FALLO = 'Guardamos el reporte, pero la foto no se pudo subir.';
  var MSG_SIN_SESION = 'Reporte guardado en este navegador. Inicia sesión para subirlo a la nube.';
  var MSG_PENDIENTE = 'No se pudo subir (revisa tu correo verificado y la conexión). Quedó guardado en este navegador.';
  var MSG_SIN_CUPO = 'Reporte guardado en este navegador, pero quedó sin la foto porque no cupo en el almacenamiento.';

  /** ¿Es `id` una ranura {uid}_N con N de 0 a 99? Devuelve N o -1. */
  function numeroDeRanura(uid, id) {
    var prefijo = uid + '_';
    if (typeof id !== 'string' || id.indexOf(prefijo) !== 0) return -1;
    var resto = id.slice(prefijo.length);
    return /^(0|[1-9][0-9]?)$/.test(resto) ? Number(resto) : -1;
  }

  /** Primera ranura {uid}_N que no está en `ids`, o null si las 100 están ocupadas. */
  function ranuraLibre(uid, ids) {
    var ocupadas = {};
    (ids || []).forEach(function (id) {
      var n = numeroDeRanura(uid, id);
      if (n !== -1) ocupadas[n] = true;
    });
    for (var n = 0; n < MAX_RANURAS; n++) {
      if (!ocupadas[n]) return uid + '_' + n;
    }
    return null;
  }

  function idsLocales(excepto) {
    return (estado.reportes || [])
      .filter(function (r) { return r !== excepto; })
      .map(function (r) { return r.id; });
  }

  function idsDeLista(lista) {
    return (lista || []).map(function (fila) { return fila.id; });
  }

  /** Campos de reportes/{id}; con_foto solo se manda cuando es true. */
  function datosReporte(r, conFoto) {
    var datos = {
      producto: r.producto,
      tienda: r.tienda,
      precio_centavos: r.precio_centavos,
      descripcion: r.descripcion,
      zona: r.zona,
      latitud: r.latitud === undefined ? null : r.latitud,
      longitud: r.longitud === undefined ? null : r.longitud,
      creado: r.creado,
    };
    if (conFoto) datos.con_foto = true;
    return datos;
  }

  /** Sube fotos/{id} y marca con_foto en el reporte. Si algo falla, no queda foto. */
  async function subirFoto(r, datos) {
    if (typeof datos !== 'string' || !datos || datos.length > MAX_BASE64 || !BASE64.test(datos)) return false;
    var subida = await Nube.guardar('fotos', r.id, {
      datos: datos,
      tipo: 'image/jpeg',
      creado: hoyIso(),
    });
    if (!subida) return false;
    var marcado = await Nube.guardar('reportes', r.id, datosReporte(r, true));
    if (!marcado) {
      await Nube.borrar('fotos', r.id);
      return false;
    }
    r.con_foto = true;
    delete r.foto;
    return true;
  }

  /** Guarda en este navegador; si la foto no cabe en el almacenamiento, el reporte queda sin ella. */
  function guardarLocal(reporte, datosFoto, mensaje, pendiente) {
    reporte.pendiente = pendiente;
    if (datosFoto) reporte.foto = datosFoto;
    estado.reportes = [reporte].concat(estado.reportes || []);
    var cabe = persistir() !== false;
    var foto = 'ninguna';
    if (datosFoto) {
      if (cabe) {
        foto = 'local';
      } else {
        delete reporte.foto;
        persistir();
        foto = 'sin-cupo';
        mensaje = MSG_SIN_CUPO;
      }
    }
    return { destino: 'local', foto: foto, mensaje: mensaje };
  }

  /** Busca la primera ranura libre en la nube (y en este navegador). */
  async function ranuraParaNuevo() {
    var uid = await Nube.uid();
    if (!uid) return { error: 'sin-sesion' };
    var lista = await Nube.listar('reportes');
    if (!lista) return { error: 'red' };
    var id = ranuraLibre(uid, idsDeLista(lista).concat(idsLocales(null)));
    return id ? { id: id } : { error: 'lleno' };
  }

  /**
   * Guarda un reporte nuevo. Con sesión usa la primera ranura libre {uid}_N y
   * sube la foto aparte; sin sesión o sin red queda en este navegador.
   * Devuelve { destino: 'nube' | 'local' | 'lleno', foto, mensaje }.
   */
  async function guardarReporte(reporte, fotoElegida) {
    var datosFoto = fotoElegida && fotoElegida.datos ? fotoElegida.datos : null;
    if (!estado.sesion) return guardarLocal(reporte, datosFoto, MSG_SIN_SESION, false);
    var ranura = await ranuraParaNuevo();
    if (ranura.error === 'lleno') return { destino: 'lleno', foto: 'ninguna', mensaje: MSG_LLENO };
    if (ranura.id) reporte.id = ranura.id;
    if (ranura.error) return guardarLocal(reporte, datosFoto, MSG_PENDIENTE, true);
    var guardado = await Nube.guardar('reportes', reporte.id, datosReporte(reporte, false));
    if (!guardado) return guardarLocal(reporte, datosFoto, MSG_PENDIENTE, true);
    reporte.pendiente = false;
    var foto = 'ninguna';
    if (datosFoto) foto = (await subirFoto(reporte, datosFoto)) ? 'subida' : 'fallo';
    estado.reportes = [reporte].concat(estado.reportes || []);
    persistir();
    var mensaje = 'Reporte guardado en la nube.';
    if (foto === 'subida') mensaje = 'Reporte y foto guardados en la nube.';
    if (foto === 'fallo') mensaje = MSG_FOTO_FALLO;
    return { destino: 'nube', foto: foto, mensaje: mensaje };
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
      '<div class="reporte-foto" id="reporte-foto-caja"></div>' +
      '<div class="sheet-botones" style="margin-top:10px">' +
      '<button class="btn btn-fantasma btn-sm" id="reporte-camara" type="button">Tomar foto</button>' +
      '<button class="btn btn-fantasma btn-sm" id="reporte-galeria" type="button">Elegir de galería</button>' +
      '</div></div>' +

      '<div class="bloque"><h3>Zona</h3>' +
      '<div class="alerta-linea"><select id="reporte-zona">' +
      (Cap ? Cap.zonas.map(function (z) { return '<option>' + esc(z) + '</option>'; }).join('') : '') +
      '</select></div></div>' +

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

    // La ubicación se pide al abrir el reporte: aparece el diálogo del
    // navegador (como en el teléfono). Si se niega, queda la zona elegida.
    var coords = null;
    if (Cap && Cap.ubicacion && Cap.ubicacion.disponible()) {
      Cap.ubicacion.obtener().then(function (c) { coords = c; }).catch(function () { coords = null; });
    }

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

      var resultado = await guardarReporte(reporte, fotoActual);
      boton.disabled = false;
      boton.textContent = 'Guardar reporte';
      avisar(resultado.mensaje);
      // Con el tope lleno el panel sigue abierto: el reporte no se guardó.
      if (resultado.destino !== 'lleno') cerrar();
    });
  }

  /**
   * Sube los reportes que quedaron pendientes. Los de id viejo (aleatorio) o
   * con la ranura ya ocupada reciben una ranura libre y cambian de id aquí.
   * Devuelve cuántos subieron; App.estadoSync dice si el tope estaba lleno.
   */
  async function sincronizar() {
    var estadoSync = { lleno: false, fotosFallidas: 0 };
    App.estadoSync = estadoSync;
    var lista = estado.reportes || [];
    var pendientes = lista.filter(function (r) { return r.pendiente; });
    if (!pendientes.length) return 0;
    var uid = await Nube.uid();
    if (!uid) return 0;
    var enNube = await Nube.listar('reportes');
    if (!enNube) return 0;
    var asignados = [];
    var subidos = 0;
    for (var i = 0; i < pendientes.length; i++) {
      var r = pendientes[i];
      var ocupados = idsDeLista(enNube).concat(idsLocales(r), asignados);
      var id = numeroDeRanura(uid, r.id) !== -1 && ocupados.indexOf(r.id) === -1
        ? r.id
        : ranuraLibre(uid, ocupados);
      if (!id) {
        estadoSync.lleno = true;
        break;
      }
      var idAnterior = r.id;
      r.id = id;
      var ok = await Nube.guardar('reportes', id, datosReporte(r, false));
      if (!ok) {
        r.id = idAnterior;
        continue;
      }
      r.pendiente = false;
      asignados.push(id);
      subidos++;
      if (r.foto && !(await subirFoto(r, r.foto))) {
        delete r.foto;
        estadoSync.fotosFallidas++;
      }
    }
    persistir();
    return subidos;
  }

  function reportePorId(id) {
    return (estado.reportes || []).filter(function (r) { return r.id === id; })[0] || null;
  }

  /**
   * Borra un reporte (y su foto de la nube, a mejor esfuerzo). Los que nunca
   * subieron solo se quitan de este navegador.
   */
  async function borrarReporte(id) {
    var r = reportePorId(id);
    if (!r) return { ok: false, mensaje: 'Ese reporte ya no está.' };
    if (!r.pendiente) {
      if (!(await Nube.uid())) {
        return { ok: false, mensaje: 'Inicia sesión para borrar el reporte de la nube.' };
      }
      if (r.con_foto) await Nube.borrar('fotos', id);
      if (!(await Nube.borrar('reportes', id))) {
        return { ok: false, mensaje: 'No se pudo borrar; revisa tu conexión.' };
      }
    }
    estado.reportes = (estado.reportes || []).filter(function (x) { return x.id !== id; });
    persistir();
    return { ok: true, mensaje: 'Reporte borrado.' };
  }

  /** Muestra la foto de un reporte en un diálogo (la lee de fotos/{id} si está en la nube). */
  async function verFoto(id) {
    var r = reportePorId(id);
    var datos = null;
    if (r && r.foto) {
      datos = r.foto;
    } else {
      var doc = await Nube.leer('fotos', id);
      if (doc && doc.tipo === 'image/jpeg') datos = doc.datos;
    }
    if (typeof datos !== 'string' || !BASE64.test(datos)) {
      avisar('No se pudo abrir la foto.');
      return false;
    }
    var panel = document.createElement('div');
    panel.className = 'sheet abierto';
    panel.id = 'sheet-foto-reporte';
    panel.innerHTML =
      '<div class="sheet-fondo" data-cerrar-foto></div>' +
      '<div class="sheet-panel" role="dialog" aria-modal="true" aria-label="Foto del reporte">' +
      '<div class="sheet-cuerpo">' +
      '<div class="sheet-fila"><div class="chips-mini"><span>Foto del reporte</span></div>' +
      '<button class="sheet-cerrar" id="foto-cerrar" type="button" aria-label="Cerrar" data-icono="x"></button></div>' +
      '<div class="reporte-foto"><img src="data:image/jpeg;base64,' + datos + '" alt="Foto del reporte"></div>' +
      '</div></div>';
    document.body.appendChild(panel);
    App.Iconos.pintar(panel);
    function cerrar() {
      if (panel.parentElement) panel.parentElement.removeChild(panel);
    }
    panel.querySelector('#foto-cerrar').addEventListener('click', cerrar);
    panel.querySelector('[data-cerrar-foto]').addEventListener('click', cerrar);
    return true;
  }

  /** Lista de «Mis reportes» (Cuenta): Ver foto (si tiene) y Borrar. */
  function htmlListaReportes() {
    return (estado.reportes || []).map(function (r) {
      var detalle = r.tienda + ' · $' + Math.round(r.precio_centavos / 100) + ' · ' + r.zona +
        (r.pendiente ? ' · sin subir' : '');
      return '<div class="opcion" data-reporte="' + esc(r.id) + '">' +
        '<span class="op-txt"><b>' + esc(r.producto) + '</b><small>' + esc(detalle) + '</small></span>' +
        (r.con_foto || r.foto
          ? '<button class="btn btn-fantasma btn-sm" type="button" data-ver-foto="' + esc(r.id) + '">Ver foto</button>'
          : '') +
        '<button class="btn btn-fantasma btn-sm" type="button" data-borrar-reporte="' + esc(r.id) + '">Borrar</button>' +
        '</div>';
    }).join('');
  }

  function engancharListaReportes(raiz, alCambiar) {
    Array.prototype.forEach.call(raiz.querySelectorAll('[data-ver-foto]'), function (boton) {
      boton.addEventListener('click', function () { verFoto(boton.getAttribute('data-ver-foto')); });
    });
    Array.prototype.forEach.call(raiz.querySelectorAll('[data-borrar-reporte]'), function (boton) {
      boton.addEventListener('click', async function () {
        boton.disabled = true;
        var r = await borrarReporte(boton.getAttribute('data-borrar-reporte'));
        avisar(r.mensaje);
        if (r.ok && alCambiar) alCambiar();
        else boton.disabled = false;
      });
    });
  }

  App.abrirReporte = abrirReporte;
  App.sincronizarReportes = sincronizar;
  App.guardarReporte = guardarReporte;
  App.borrarReporte = borrarReporte;
  App.verFoto = verFoto;
  App.ranuraLibre = ranuraLibre;
  App.htmlListaReportes = htmlListaReportes;
  App.engancharListaReportes = engancharListaReportes;
  App.estadoSync = { lleno: false, fotosFallidas: 0 };
})(window.CazaApp);
