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
  var Validacion = W.CazaValidacion;

  var App = (window.CazaApp = window.CazaApp || {});
  App.Datos = Datos; App.Util = Util; App.Estado = Estado; App.Filtros = Filtros;
  App.Cuentas = Cuentas; App.Componentes = Componentes; App.Producto = Producto;
  App.Navegacion = Navegacion; App.Iconos = Iconos; App.Auth = Auth; App.Avisos = Avisos;
  App.Validacion = Validacion;

  var almacen = Cuentas.crearAlmacen(W.localStorage, 'cazaofertas.v1');
  var guardado = almacen.leer();
  var R = (App.runtime = {
    catalogoActivo: Datos.PRODUCTOS,
    fuenteDatos: 'catálogo local',
    solicitudApi: 0,
    reales: null,
    productosReales: [],
    listaBase: [],
    paginaCargada: 0,
    mapaVista: {},
    observadorFin: null,
    historialReal: {},
    PAGINA: 12,
  });
  var I = (App.intencion = { pendiente: null });
  var estado = (App.estado = {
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
  });

  function $(selector, raiz) { return (raiz || document).querySelector(selector); }
  function esc(texto) {
    return String(texto == null ? '' : texto)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;')
      .replace(/>/g, '&gt;').replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function propio(objeto, llave) {
    return !!objeto && Object.prototype.hasOwnProperty.call(objeto, llave);
  }
  function persistir() {
    almacen.guardar({ favoritos: estado.favoritos, alertas: estado.alertas, snapshots: estado.snapshots });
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
    temporizadorToast = W.setTimeout(function () { toast.classList.remove('visible'); }, 2600);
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
      elemento.textContent = valor + ' de ' + R.catalogoActivo.length + ' productos';
      if (t < 1) W.requestAnimationFrame(paso);
    }
    W.requestAnimationFrame(paso);
  }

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
    var enlaceValido = modulo && modulo.esHttps ? modulo.esHttps(oferta.enlace) : false;
    var minutos = modulo && modulo.minutosDesde
      ? modulo.minutosDesde(oferta.fecha || (R.reales && R.reales.actualizadoEn))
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


  /** Acción que quedó pendiente de iniciar sesión. */

  function retomarIntencion() {
    var accion = I.pendiente;
    I.pendiente = null;
    if (typeof accion === 'function') setTimeout(accion, 220);
  }

  
/* ---------- Guardados (favoritos) ---------- */

  function productoPorId(id) {
    var llave = String(id == null ? '' : id);
    if (propio(R.mapaVista, llave)) return R.mapaVista[llave];
    if (propio(estado.snapshots, llave)) return estado.snapshots[llave];
    var base = llave.split('~')[0];
    return Estado.porId(R.catalogoActivo, base) ||
      Estado.porId(R.productosReales, base) ||
      Estado.porId(Datos.PRODUCTOS, base) ||
      (propio(estado.snapshots, base) ? estado.snapshots[base] : null) || null;
  }

  /** Guarda o quita un producto de guardados y refresca la interfaz. */
  function alternarGuardado(producto) {
    if (!producto) return false;
    estado.favoritos = Cuentas.alternarFavorito(estado.favoritos, producto.id);
    var guardado = Cuentas.esFavorito(estado.favoritos, producto.id);
    if (guardado) estado.snapshots[producto.id] = producto;
    else delete estado.snapshots[producto.id];
    persistir();
    App.renderTodo();
    refrescarCorazones(producto.id, guardado);
    avisar(guardado ? 'Guardado en tus productos.' : 'Quitado de guardados.');
    return guardado;
  }

  function refrescarCorazones(id, activo) {
    var selector = '[data-fav="' + (typeof CSS !== 'undefined' && CSS.escape ? CSS.escape(String(id)) : String(id)) + '"]';
    var nodos = document.querySelectorAll(selector);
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
    var modulo = W.CazaOfertas;
    if (producto.enlace && modulo && modulo.esHttps(producto.enlace)) return producto.enlace;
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
      '<div class="leyenda"><span>' + esc(fechaCorta(serie[0].d)) + '</span><span>' + esc(fechaCorta(serie[serie.length - 1].d)) + '</span></div></div>';
  }

  function bloqueHistorial(producto) {
    var clave = producto.clave;
    if (!clave) return '';
    var serie = Array.isArray(R.historialReal[clave]) ? R.historialReal[clave] : [];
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


  App.$ = $; App.esc = esc; App.persistir = persistir; App.avisar = avisar;
  App.animarConteo = animarConteo; App.movimientoActivo = movimientoActivo;
  App.animarTarjetas = animarTarjetas; App.animarPanelFicha = animarPanelFicha;
  App.burbujaEn = burbujaEn; App.mostrarImagenesFeed = mostrarImagenesFeed;
  App.claveTiendaReal = claveTiendaReal; App.ofertaRealAProducto = ofertaRealAProducto;
  App.productoPorId = productoPorId; App.alternarGuardado = alternarGuardado;
  App.refrescarCorazones = refrescarCorazones; App.renderGuardados = renderGuardados;
  App.enlaceDeProducto = enlaceDeProducto; App.irALaPagina = irALaPagina;
  App.fechaCorta = fechaCorta; App.graficaReal = graficaReal; App.bloqueHistorial = bloqueHistorial;
  App.retomarIntencion = retomarIntencion;
})();
