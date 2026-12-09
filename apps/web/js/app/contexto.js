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
  var Tiendas = W.CazaTiendas;

  var App = (window.CazaApp = window.CazaApp || {});
  App.Datos = Datos; App.Util = Util; App.Estado = Estado; App.Filtros = Filtros;
  App.Cuentas = Cuentas; App.Componentes = Componentes; App.Producto = Producto;
  App.Navegacion = Navegacion; App.Iconos = Iconos; App.Auth = Auth; App.Avisos = Avisos;
  App.Validacion = Validacion;

  var almacen = Cuentas.crearAlmacen(W.localStorage, 'cazaofertas.v1');
  // Guardados con el id viejo (real-rN-clave) o del catálogo de ejemplo se
  // pasan al formato actual una sola vez (#109).
  var guardado = Cuentas.migrarGuardados(almacen.leer());
  if (guardado.cambio) {
    almacen.guardar({
      favoritos: guardado.favoritos,
      alertas: guardado.alertas,
      snapshots: guardado.snapshots,
      reportes: guardado.reportes,
      avisos: guardado.avisos,
    });
  }
  var R = (App.runtime = {
    // Solo ofertas reales: el catálogo de ejemplo (js/datos.js) ya no se
    // muestra (#109). estadoFeed: 'cargando' | 'listo' | 'error'.
    catalogoActivo: [],
    estadoFeed: 'cargando',
    fuenteDatos: '',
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
    reportes: Array.isArray(guardado.reportes) ? guardado.reportes : [],
    avisos: guardado.avisos !== false,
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
  /** Guarda en este navegador; devuelve false si no cupo (cuota llena). */
  function persistir() {
    return almacen.guardarSeguro({
      favoritos: estado.favoritos,
      alertas: estado.alertas,
      snapshots: estado.snapshots,
      reportes: estado.reportes,
      avisos: estado.avisos,
    });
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
  /** «26 ofertas», o «3 de 26 ofertas» al buscar o filtrar por categoría. */
  function textoConteo(valor) {
    var catalogo = R.catalogoActivo.length;
    return estado.consulta || estado.categoria !== 'Todas'
      ? valor + ' de ' + Util.plural(catalogo, 'oferta')
      : Util.plural(valor, 'oferta');
  }

  function animarConteo(elemento, total) {
    if (R.estadoFeed !== 'listo') {
      elemento.dataset.valor = '0';
      elemento.textContent = '';
      return;
    }
    var desde = Number(elemento.dataset.valor || 0);
    elemento.dataset.valor = String(total);
    elemento.classList.remove('animando');
    void elemento.offsetWidth;
    elemento.classList.add('animando');
    var inicio = performance.now();
    function paso(ahora) {
      var t = Math.min(1, (ahora - inicio) / 380);
      var valor = Math.round(desde + (total - desde) * t);
      elemento.textContent = textoConteo(valor);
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
    return Tiendas.registrarTienda(Datos.TIENDAS, nombre);
  }

  function ofertaRealAProducto(oferta, indice) {
    var modulo = W.CazaOfertas;
    var enlaceValido = modulo && modulo.esHttps ? modulo.esHttps(oferta.enlace) : false;
    var minutos = modulo && modulo.minutosDesde
      ? modulo.minutosDesde(oferta.fecha || (R.reales && R.reales.actualizadoEn))
      : null;
    var tienda = claveTiendaReal(oferta.tienda);
    var clave = oferta.clave || String(oferta.enlace || '').split('-').pop();
    return {
      // La clave de Promodescuentos no cambia entre actualizaciones del feed;
      // oferta.id antes llevaba la posición (rN-clave) y sí cambiaba (#109).
      id: 'real-' + (clave || oferta.id || indice),
      nombre: oferta.titulo || 'Oferta real',
      marca: oferta.tienda || 'Tienda',
      categoria: oferta.categoria || 'Otros',
      img:
        mostrarImagenesFeed() && modulo
          ? modulo.imagenProxy(oferta.imagen)
          : '',
      desc: 'Oferta real publicada en ' + (oferta.tienda || 'la tienda') + '.',
      enlace: oferta.enlace || '',
      clave: clave,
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

  /** El producto en las ofertas de hoy, o null si ya no está en el feed. */
  function productoActual(id) {
    var llave = String(id == null ? '' : id);
    return Estado.porId(R.productosReales, llave) || null;
  }

  /**
   * Primero las ofertas de hoy; si ya no están, la copia guardada (snapshot)
   * para poder mostrar y borrar el guardado o la alerta.
   */
  function productoPorId(id) {
    var llave = String(id == null ? '' : id);
    if (propio(R.mapaVista, llave)) return R.mapaVista[llave];
    return productoActual(llave) ||
      Estado.porId(R.catalogoActivo, llave) ||
      (propio(estado.snapshots, llave) ? estado.snapshots[llave] : null);
  }

  /** Quita un guardado; conserva su snapshot si una alerta todavía lo usa. */
  function quitarGuardado(id) {
    var llave = String(id == null ? '' : id);
    estado.favoritos = estado.favoritos.filter(function (f) {
      return f !== llave;
    });
    var usadoPorAlerta = estado.alertas.some(function (a) {
      return a.productoId === llave;
    });
    if (!usadoPorAlerta) delete estado.snapshots[llave];
    persistir();
    if (App.Nube && estado.sesion) App.Nube.borrar('favoritos', llave);
    App.renderTodo();
    refrescarCorazones(llave, false);
    avisar('Quitado de Guardados.');
  }

  /** Guarda o quita un producto de guardados y refresca la interfaz. */
  function alternarGuardado(producto) {
    if (!producto) return false;
    if (Cuentas.esFavorito(estado.favoritos, producto.id)) {
      quitarGuardado(producto.id);
      return false;
    }
    estado.favoritos = Cuentas.alternarFavorito(estado.favoritos, producto.id);
    estado.snapshots[producto.id] = producto;
    persistir();
    if (App.Nube && estado.sesion) {
      var mejorFav = Estado.mejor(producto);
      App.Nube.guardar('favoritos', producto.id, {
        producto: String(producto.nombre || '').slice(0, 120),
        tienda: String(Datos.TIENDAS[mejorFav.t] && Datos.TIENDAS[mejorFav.t].nombre || 'Tienda').slice(0, 80),
        precio_centavos: mejorFav.precio,
        moneda: 'MXN',
        creado: new Date().toISOString(),
      });
    }
    App.renderTodo();
    refrescarCorazones(producto.id, true);
    avisar('Agregado a Guardados.');
    return true;
  }

  function refrescarCorazones(id, activo) {
    var selector = '[data-fav="' + (typeof CSS !== 'undefined' && CSS.escape ? CSS.escape(String(id)) : String(id)) + '"]';
    var nodos = document.querySelectorAll(selector);
    Array.prototype.forEach.call(nodos, function (nodo) {
      nodo.classList.toggle('activo', activo);
      nodo.setAttribute('aria-pressed', activo ? 'true' : 'false');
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
      var hoy = new Date().toISOString().slice(0, 10);
      var cuando = serie[0].d === hoy ? 'hoy' : 'el ' + fechaCorta(serie[0].d);
      return '<div class="bloque"><h3>Historial de precio</h3>' +
        '<p class="nota">Precio registrado ' + esc(cuando) + ': <strong>' + esc(Util.pesos(serie[0].p)) + '</strong>.</p></div>';
    }
    var primero = serie[0].p;
    var ultimo = serie[serie.length - 1].p;
    var delta = Math.round(((ultimo - primero) / primero) * 100);
    return '<div class="bloque"><h3>Historial de precio</h3>' +
      '<div class="grafica-cab"><strong>' + esc(Util.pesos(ultimo)) + '</strong><span class="' + (delta <= 0 ? 'baja' : 'sube') + '">' + (delta <= 0 ? '−' : '+') + Math.abs(delta) + '%</span></div>' +
      graficaReal(serie) +
      '<p class="nota-precios"><span class="ico" data-icono="alerta"></span> Precio registrado en ' + serie.length + ' días distintos.</p></div>';
  }


  /** Trae los guardados de la nube y los mezcla con los del teléfono. */
  async function cargarFavoritosNube() {
    if (!App.Nube || !estado.sesion) return 0;
    var lista = await App.Nube.listar('favoritos');
    if (!lista) return 0;
    var nuevos = 0;
    lista.forEach(function (fila) {
      if (!fila || !fila.id) return;
      if (estado.favoritos.indexOf(fila.id) === -1) {
        estado.favoritos.push(fila.id);
        nuevos++;
      }
    });
    if (nuevos) {
      persistir();
      App.renderTodo();
    }
    return nuevos;
  }
  App.cargarFavoritosNube = cargarFavoritosNube;

  App.Capacidades = typeof window !== 'undefined' ? window.CazaCapacidades : null;
  App.Nube = typeof window !== 'undefined' ? window.CazaNube : null;
  App.$ = $; App.esc = esc; App.persistir = persistir; App.avisar = avisar;
  App.animarConteo = animarConteo; App.movimientoActivo = movimientoActivo;
  App.animarTarjetas = animarTarjetas; App.animarPanelFicha = animarPanelFicha;
  App.burbujaEn = burbujaEn; App.mostrarImagenesFeed = mostrarImagenesFeed;
  App.claveTiendaReal = claveTiendaReal; App.ofertaRealAProducto = ofertaRealAProducto;
  App.productoPorId = productoPorId; App.alternarGuardado = alternarGuardado;
  App.productoActual = productoActual; App.quitarGuardado = quitarGuardado;
  App.refrescarCorazones = refrescarCorazones; App.renderGuardados = renderGuardados;
  App.enlaceDeProducto = enlaceDeProducto; App.irALaPagina = irALaPagina;
  App.fechaCorta = fechaCorta; App.graficaReal = graficaReal; App.bloqueHistorial = bloqueHistorial;
  App.retomarIntencion = retomarIntencion;
})();
