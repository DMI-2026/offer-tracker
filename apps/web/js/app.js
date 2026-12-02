/* Arranque de la app web de Cazaofertas.
 *
 * Cablea los módulos compartidos (datos, filtros, estado, cuentas y
 * componentes) con el marcado de index.html. La sesión de esta web es una
 * demostración local: la autenticación real vive en apps/mobile con Firebase.
 */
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

  if (!Datos || !Util || !Estado || !Filtros || !Cuentas || !Iconos) return;
  Iconos.pintar(document);

  function $(selector, raiz) {
    return (raiz || document).querySelector(selector);
  }
  function esc(texto) {
    return String(texto == null ? '' : texto)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  var almacen = Cuentas.crearAlmacen(W.localStorage, 'cazaofertas.v1');
  var guardado = almacen.leer();
  var catalogoActivo = Datos.PRODUCTOS;
  var fuenteDatos = 'catálogo local';
  var solicitudApi = 0;
  var reales = null;
  var estado = {
    consulta: '',
    categoria: 'Todas',
    precio: 'todos',
    tiendas: [],
    orden: 'precio',
    favoritos: Array.isArray(guardado.favoritos) ? guardado.favoritos : [],
    alertas: Array.isArray(guardado.alertas) ? guardado.alertas : [],
    carrito: Array.isArray(guardado.carrito) ? guardado.carrito : [],
    favDatos: guardado.favDatos && typeof guardado.favDatos === 'object' ? guardado.favDatos : {},
    sesion: guardado.sesion || null,
    vista: 'inicio',
  };

  function persistir() {
    almacen.guardar({
      favoritos: estado.favoritos,
      alertas: estado.alertas,
      carrito: estado.carrito,
      favDatos: estado.favDatos,
      sesion: estado.sesion,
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
    temporizadorToast = W.setTimeout(function () {
      toast.classList.remove('visible');
    }, 2600);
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
      elemento.textContent = valor + ' de ' + catalogoActivo.length + ' productos';
      if (t < 1) W.requestAnimationFrame(paso);
    }
    W.requestAnimationFrame(paso);
  }

  /* ---------- Controles de búsqueda y filtros ---------- */

  var parrafoInicio = $('#vista-inicio > p');
  parrafoInicio.insertAdjacentHTML(
    'afterend',
    '<div class="chips" id="chips-categorias" aria-label="Categorías"></div>' +
      '<div class="filtros" id="barra-filtros">' +
      '<button class="filtro-btn" id="f-precio" type="button" data-icono="filtro">Precio <span class="filtro-num" id="num-precio" hidden></span></button>' +
      '<button class="filtro-btn" id="f-tiendas" type="button" data-icono="store">Tiendas <span class="filtro-num" id="num-tiendas" hidden></span></button>' +
      '<button class="filtro-btn" id="f-orden" type="button" data-icono="flecha"><span id="texto-orden">Orden</span></button>' +
      '</div>'
  );

  var panel = document.createElement('div');
  panel.className = 'panel-filtros';
  panel.id = 'panel-filtros';
  panel.innerHTML =
    '<div class="panel-fondo" data-cerrar-panel></div>' +
    '<div class="panel-caja" id="panel-caja" role="dialog" aria-modal="true" aria-label="Filtros">' +
    '<div class="panel-cab"><h3>Filtros</h3><button class="icono-mini" type="button" data-cerrar-panel aria-label="Cerrar filtros" data-icono="x"></button></div>' +
    '<div class="panel-cuerpo">' +
    '<p class="panel-titulo">Precio mínimo</p><div class="panel-chips" id="op-precio"></div>' +
    '<p class="panel-titulo">Tiendas</p><div class="panel-chips" id="op-tiendas"></div>' +
    '<p class="panel-titulo">Ordenar por</p><div class="panel-chips" id="op-orden"></div>' +
    '</div>' +
    '<div class="panel-pie"><button class="btn btn-fantasma btn-sm" id="btn-limpiar-panel" type="button">Limpiar filtros</button>' +
    '<button class="btn btn-amarillo btn-sm" id="btn-aplicar-panel" type="button">Ver resultados</button></div>' +
    '</div>';
  document.body.appendChild(panel);
  Iconos.pintar(panel);

  var RANGOS = [
    ['todos', 'Todos'],
    ['bajo', 'Bajo $1,000'],
    ['medio', '$1,000 a $5,000'],
    ['alto', 'Alto'],
  ];
  var ORDENES = [
    ['precio', 'Menor precio'],
    ['ahorro', 'Mayor ahorro'],
  ];

  function renderOpciones() {
    $('#op-precio').innerHTML = RANGOS.map(function (op) {
      return '<button class="pchip' + (estado.precio === op[0] ? ' on' : '') + '" data-precio="' + op[0] + '" type="button">' + esc(op[1]) + '</button>';
    }).join('');
    $('#op-tiendas').innerHTML = Object.keys(Datos.TIENDAS).map(function (clave) {
      var activa = estado.tiendas.indexOf(clave) !== -1;
      return '<button class="pchip' + (activa ? ' on' : '') + '" data-tienda="' + clave + '" type="button">' + esc(Datos.TIENDAS[clave].nombre) + '</button>';
    }).join('');
    $('#op-orden').innerHTML = ORDENES.map(function (op) {
      return '<button class="pchip' + (estado.orden === op[0] ? ' on' : '') + '" data-orden="' + op[0] + '" type="button">' + esc(op[1]) + '</button>';
    }).join('');

    $('#chips-categorias').innerHTML = Datos.CATEGORIAS.map(function (cat) {
      return '<button class="chip' + (estado.categoria === cat ? ' activa' : '') + '" data-cat="' + esc(cat) + '" type="button">' + esc(cat) + '</button>';
    }).join('');

    var numPrecio = $('#num-precio');
    numPrecio.hidden = estado.precio === 'todos';
    numPrecio.textContent = estado.precio === 'todos' ? '' : '1';
    var numTiendas = $('#num-tiendas');
    numTiendas.hidden = estado.tiendas.length === 0;
    numTiendas.textContent = estado.tiendas.length ? String(estado.tiendas.length) : '';
    $('#texto-orden').textContent = estado.orden === 'ahorro' ? 'Ahorro' : 'Precio';
  }

  function abrirPanel() {
    panel.classList.add('abierto');
  }
  function cerrarPanel() {
    panel.classList.remove('abierto');
  }

  panel.addEventListener('click', function (evento) {
    var destino = evento.target.closest('[data-precio], [data-tienda], [data-orden], [data-cerrar-panel], #btn-limpiar-panel, #btn-aplicar-panel');
    if (!destino) return;
    if (destino.hasAttribute('data-cerrar-panel') || destino.id === 'btn-aplicar-panel') {
      cerrarPanel();
      renderTodo();
      return;
    }
    if (destino.id === 'btn-limpiar-panel') {
      estado.precio = 'todos';
      estado.tiendas = [];
      estado.orden = 'precio';
      estado.categoria = 'Todas';
      renderOpciones();
      return;
    }
    if (destino.dataset.precio) estado.precio = destino.dataset.precio;
    if (destino.dataset.tienda) {
      var clave = destino.dataset.tienda;
      var indice = estado.tiendas.indexOf(clave);
      if (indice === -1) estado.tiendas.push(clave);
      else estado.tiendas.splice(indice, 1);
    }
    if (destino.dataset.orden) estado.orden = destino.dataset.orden;
    renderOpciones();
  });

  $('#f-precio').addEventListener('click', abrirPanel);
  $('#f-tiendas').addEventListener('click', abrirPanel);
  $('#f-orden').addEventListener('click', abrirPanel);
  $('#chips-categorias').addEventListener('click', function (evento) {
    var chip = evento.target.closest('[data-cat]');
    if (!chip) return;
    estado.categoria = chip.dataset.cat;
    renderOpciones();
    renderTodo();
  });
  $('#btn-reset-filtros').addEventListener('click', function () {
    estado.consulta = '';
    $('#input-busqueda').value = '';
    $('#btn-limpiar').hidden = true;
    estado.categoria = 'Todas';
    estado.precio = 'todos';
    estado.tiendas = [];
    estado.orden = 'precio';
    renderOpciones();
    renderTodo();
  });

  var inputBusqueda = $('#input-busqueda');
  var btnLimpiar = $('#btn-limpiar');
  inputBusqueda.addEventListener('input', function () {
    estado.consulta = inputBusqueda.value;
    btnLimpiar.hidden = !inputBusqueda.value;
    renderTodo();
  });
  btnLimpiar.addEventListener('click', function () {
    inputBusqueda.value = '';
    estado.consulta = '';
    btnLimpiar.hidden = true;
    inputBusqueda.focus();
    renderTodo();
  });

  /* ---------- Tarjetas, ficha y listas ---------- */

  function tarjeta(producto) {
    var mejor = Estado.mejor(producto);
    var ahorro = Estado.ahorroPct(producto);
    var fav = Cuentas.esFavorito(estado.favoritos, producto.id);
    var tiendas = Estado.ordenadas(producto).slice(0, 3).map(function (oferta) {
      return '<span title="' + esc(Datos.TIENDAS[oferta.t].nombre) + '" data-icono="' + esc(Datos.TIENDAS[oferta.t].icono) + '"></span>';
    }).join('');
    return (
      '<article class="card" data-producto="' + esc(producto.id) + '" tabindex="0" role="button" aria-label="Ver ' + esc(producto.nombre) + '">' +
      '<div class="card-img">' + Componentes.crearImagen(producto.img, producto.nombre) +
      (ahorro > 0 ? '<span class="descuento">−' + ahorro + '%</span>' : '') +
      '<button class="card-fav' + (fav ? ' activo' : '') + '" type="button" data-fav="' + esc(producto.id) + '" aria-label="' + (fav ? 'Quitar de favoritos' : 'Guardar en favoritos') + '" data-icono="heart"></button>' +
      '</div><div class="card-cuerpo"><div class="card-nombre">' + esc(producto.nombre) + '</div>' +
      '<div class="card-precio"><strong>' + esc(Util.pesos(mejor.precio)) + '</strong><span>' + esc(Datos.TIENDAS[mejor.t].nombre) + '</span></div>' +
      '<div class="tiendas-mini">' + tiendas + '</div></div></article>'
    );
  }

  async function renderInicio() {
    var token = ++solicitudApi;
    catalogoActivo = Datos.PRODUCTOS;
    fuenteDatos = 'catálogo local';

    if (estado.consulta && W.CazaApi) {
      $('#fuente-datos').textContent = 'consultando API…';
      try {
        var respuesta = await W.CazaApi.buscar(estado.consulta, Datos.PRODUCTOS);
        if (token !== solicitudApi) return;
        if (respuesta.productos.length) {
          catalogoActivo = respuesta.productos;
          fuenteDatos = respuesta.fuente === 'catalogo-simulado'
            ? 'API con respaldo'
            : 'API Express';
        }
      } catch (error) {
        if (token !== solicitudApi) return;
        fuenteDatos = 'catálogo local (API no disponible)';
      }
    }
    $('#fuente-datos').textContent = fuenteDatos;

    var lista = Filtros.buscar(catalogoActivo, {
      consulta: estado.consulta,
      categoria: estado.categoria,
      precio: estado.precio,
      tiendas: estado.tiendas,
      orden: estado.orden,
    });
    animarConteo($('#conteo-ofertas'), lista.length);
    $('#grid-productos').innerHTML = lista.map(tarjeta).join('');
    $('#vacio-busqueda').hidden = lista.length > 0;
    Componentes.engancharImagenes($('#grid-productos'));
    Iconos.pintar($('#grid-productos'));
  }

  function renderFavoritos() {
    var productos = estado.favoritos.map(function (id) {
      var mock = Estado.porId(Datos.PRODUCTOS, id);
      if (mock) {
        return { id: id, nombre: mock.nombre, img: mock.img, precio: Estado.precioMin(mock), marca: mock.marca, real: false };
      }
      var real = realPorId(id) || estado.favDatos[id];
      if (!real) return null;
      return {
        id: id,
        nombre: real.titulo || real.nombre || 'Oferta',
        img: real.imagen || '',
        precio: real.precioCentavos || real.precio || 0,
        marca: real.tienda || 'Tienda',
        real: true,
      };
    }).filter(Boolean);
    $('#conteo-favoritos').textContent = productos.length + ' guardados';
    $('#lista-favoritos').innerHTML = productos.length
      ? productos.map(function (producto) {
          return '<div class="fila"><img src="' + esc(producto.img) + '" alt="" loading="lazy">' +
            '<div class="fila-info"><h4>' + esc(producto.nombre) + '</h4><p>' + esc(producto.marca) + '</p>' +
            '<span class="precio">' + esc(Util.pesos(producto.precio)) + '</span></div>' +
            '<div class="fila-acciones"><button class="icono-mini" type="button" ' + (producto.real ? 'data-ver-real' : 'data-ver') + '="' + esc(producto.id) + '" aria-label="Ver ficha" data-icono="flecha"></button>' +
            '<button class="icono-mini" type="button" data-quitar-fav="' + esc(producto.id) + '" aria-label="Quitar de favoritos" data-icono="x"></button></div></div>';
        }).join('')
      : '<div class="vacio"><div class="vacio-icono" data-icono="heart"></div><p>Aún no guardas productos.</p></div>';
    Iconos.pintar($('#lista-favoritos'));
    Componentes.engancharImagenes($('#lista-favoritos'));
  }

  function renderAlertas() {
    $('#conteo-alertas').textContent = estado.alertas.length + ' alertas';
    $('#lista-alertas').innerHTML = estado.alertas.length
      ? estado.alertas.map(function (alerta) {
          var mock = Estado.porId(Datos.PRODUCTOS, alerta.productoId);
          var real = realPorId(alerta.productoId);
          var nombre = mock ? mock.nombre : (alerta.nombre || (real ? real.titulo : ''));
          var imagen = mock ? mock.img : (alerta.imagen || (real ? W.CazaOfertas.imagenProxy(real.imagen) : ''));
          var actual = mock ? Estado.precioMin(mock) : (alerta.precio || (real ? real.precioCentavos : 0));
          if (!nombre) return '';
          var alcanzado = actual <= alerta.objetivo;
          return '<div class="fila"><img src="' + esc(imagen) + '" alt="" loading="lazy">' +
            '<div class="fila-info"><h4>' + esc(nombre) + '</h4><p>Avisar bajo ' + esc(Util.pesos(alerta.objetivo)) + '</p>' +
            '<span class="etiqueta' + (alcanzado ? ' alcanzado' : '') + '">' + (alcanzado ? 'Precio alcanzado' : alerta.activa ? 'Activa' : 'Pausada') + '</span></div>' +
            '<div class="fila-acciones"><button class="interruptor' + (alerta.activa ? ' activo' : '') + '" type="button" data-alerta-toggle="' + esc(alerta.id) + '" aria-label="Activar o pausar alerta" aria-pressed="' + !!alerta.activa + '"></button>' +
            '<button class="icono-mini" type="button" data-alerta-borrar="' + esc(alerta.id) + '" aria-label="Borrar alerta" data-icono="x"></button></div></div>';
        }).join('')
      : '<div class="vacio"><div class="vacio-icono" data-icono="bell"></div><p>Crea una alerta desde la ficha de un producto.</p></div>';
    Iconos.pintar($('#lista-alertas'));
  }

  function renderPerfil() {
    var contenedor = $('#perfil-contenido');
    if (!estado.sesion) {
      contenedor.innerHTML =
        '<div class="perfil-form"><h3>Inicia sesión</h3>' +
        '<p>Guarda favoritos y alertas en este dispositivo. La autenticación real de la app móvil usa Firebase Auth.</p>' +
        '<button class="btn btn-amarillo btn-bloque" id="btn-entrar" type="button">Entrar</button></div>';
      $('#btn-entrar').addEventListener('click', function () {
        abrirAuth('login');
      });
      return;
    }
    contenedor.innerHTML =
      '<div class="perfil-tarjeta"><div class="perfil-avatar" data-icono="user"></div>' +
      '<h3>' + esc(estado.sesion.nombre || estado.sesion.correo) + '</h3>' +
      '<p>' + esc(estado.sesion.correo) + '</p></div>' +
      '<div class="perfil-stats"><div class="caja"><strong>' + estado.favoritos.length + '</strong><span>Guardados</span></div>' +
      '<div class="caja"><strong>' + estado.alertas.length + '</strong><span>Alertas</span></div>' +
      '<div class="caja"><strong>' + Datos.PRODUCTOS.length + '</strong><span>Productos</span></div></div>' +
      '<div class="bloque-opciones">' +
      '<div class="opcion"><span class="op-ico" data-icono="privacidad"></span><span class="op-txt"><b>Privacidad</b><small>Sesión local de demostración. No se envían datos a ningún servidor.</small></span></div>' +
      '<button class="opcion" id="btn-salir" type="button"><span class="op-ico" data-icono="salir"></span><span class="op-txt"><b>Cerrar sesión</b><small>Vuelve a la vista pública.</small></span><span class="ico" data-icono="flecha"></span></button>' +
      '</div><p class="version">Cazaofertas v1.0 · web de demostración</p>';
    Iconos.pintar(contenedor);
    $('#btn-salir').addEventListener('click', function () {
      estado.sesion = null;
      persistir();
      renderPerfil();
      renderCuenta();
      avisar('Sesión cerrada.');
    });
  }

  function iconoTienda(nombre) {
    var n = Util.normalizar(nombre || '');
    if (n.indexOf('amazon') !== -1) return 'package';
    if (n.indexOf('mercado') !== -1) return 'tag';
    if (n.indexOf('liverpool') !== -1) return 'bag';
    if (n.indexOf('walmart') !== -1 || n.indexOf('bodega') !== -1) return 'cart';
    return 'store';
  }

  function realPorId(id) {
    if (!reales) return null;
    for (var i = 0; i < reales.ofertas.length; i++) {
      if (reales.ofertas[i].id === id) return reales.ofertas[i];
    }
    return null;
  }

  function minutosDe(oferta) {
    if (!W.CazaOfertas || !reales) return null;
    return W.CazaOfertas.minutosDesde(oferta.fecha || reales.actualizadoEn);
  }

  function tarjetaReal(oferta) {
    var fav = Cuentas.esFavorito(estado.favoritos, oferta.id);
    var minutos = minutosDe(oferta);
    var imagen = W.CazaOfertas.imagenProxy(oferta.imagen);
    return '<article class="card" data-real="' + esc(oferta.id) + '" tabindex="0" role="button" aria-label="Ver ' + esc(oferta.titulo) + '">' +
      '<div class="card-img">' +
      '<img src="' + esc(imagen) + '" alt="' + esc(oferta.titulo) + '" loading="lazy" decoding="async" referrerpolicy="no-referrer" data-real-img>' +
      (oferta.descuentoPct ? '<span class="descuento">−' + oferta.descuentoPct + '%</span>' : '') +
      '<button class="card-fav' + (fav ? ' activo' : '') + '" type="button" data-fav-real="' + esc(oferta.id) + '" aria-label="' + (fav ? 'Quitar de favoritos' : 'Guardar en favoritos') + '" data-icono="heart"></button>' +
      '</div><div class="card-cuerpo">' +
      '<div class="card-nombre">' + esc(oferta.titulo) + '</div>' +
      '<div class="card-precio"><strong>' + esc(Util.pesos(oferta.precioCentavos)) + '</strong><span>' + esc(oferta.tienda) + '</span></div>' +
      '<div class="tiendas-mini"><span title="' + esc(oferta.tienda) + '" data-icono="' + iconoTienda(oferta.tienda) + '"></span>' +
      (minutos == null ? '' : '<span class="mini-cuando">' + esc(Util.hace(minutos)) + '</span>') +
      '</div></div></article>';
  }

  /** Guarda un resumen de la oferta real para favoritos, alertas y carrito. */
  function resumenReal(oferta) {
    return {
      id: oferta.id,
      titulo: oferta.titulo,
      tienda: oferta.tienda,
      precio: oferta.precioCentavos,
      imagen: W.CazaOfertas.imagenProxy(oferta.imagen),
      enlace: oferta.enlace,
      categoria: oferta.categoria,
      descripcion: oferta.descripcion,
      descuentoPct: oferta.descuentoPct || null,
    };
  }

  function renderReales() {
    var seccion = $('#reales');
    var grid = $('#reales-grid');
    if (!seccion || !grid) return;
    var modulo = W.CazaOfertas;
    if (!modulo || !reales || !reales.ofertas.length) {
      seccion.hidden = true;
      return;
    }
    var lista = modulo.filtrar(reales.ofertas, estado.consulta, estado.tiendas.length === 1 ? estado.tiendas[0] : '').slice(0, 18);
    seccion.hidden = false;
    if (!lista.length) {
      grid.innerHTML = '<div class="vacio"><div class="vacio-icono" data-icono="search"></div><p>Ninguna oferta coincide con tu búsqueda.</p></div>';
      Iconos.pintar(grid);
      var vacioDato = $('#reales-dato');
      if (vacioDato) vacioDato.textContent = '0 ofertas';
      return;
    }
    grid.innerHTML = lista.map(tarjetaReal).join('');
    Iconos.pintar(grid);
    Componentes.engancharImagenes(grid);
    Array.prototype.forEach.call(grid.querySelectorAll('[data-real-img]'), function (img) {
      img.addEventListener('error', function () {
        img.parentNode.classList.add('sin-foto');
      });
    });
    var dato = $('#reales-dato');
    if (dato) {
      var actualizado = modulo.minutosDesde(reales.actualizadoEn);
      dato.textContent = lista.length + (actualizado == null ? '' : ' · hace ' + (actualizado < 60 ? actualizado + ' min' : Math.floor(actualizado / 60) + ' h'));
    }
  }

  async function cargarOfertasReales() {
    var modulo = W.CazaOfertas;
    if (!modulo) return;
    var datos = await modulo.cargar();
    if (!datos || !datos.ofertas || !datos.ofertas.length) {
      // Sin feed: se queda el catálogo local como respaldo.
      var bloqueRespaldo = $('#bloque-catalogo');
      if (bloqueRespaldo) bloqueRespaldo.hidden = false;
      var fuenteRespaldo = $('#fuente-datos');
      if (fuenteRespaldo) fuenteRespaldo.textContent = 'catálogo local (sin conexión)';
      renderInicio();
      return;
    }
    reales = datos;
    var fuente = $('#fuente-datos');
    if (fuente) fuente.textContent = 'ofertas reales';
    var bloque = $('#bloque-catalogo');
    if (bloque) bloque.hidden = true;
    var chips = $('.chips');
    var filtros = $('.filtros');
    if (chips) chips.hidden = true;
    if (filtros) filtros.hidden = true;
    renderReales();
  }

  function renderCuenta() {
    var etiqueta = $('#cuenta-txt');
    if (!etiqueta) return;
    if (estado.sesion) {
      var nombre = (estado.sesion.nombre || estado.sesion.correo || '').split('@')[0];
      etiqueta.textContent = nombre.charAt(0).toUpperCase() + nombre.slice(1);
    } else {
      etiqueta.textContent = 'Ingresa';
    }
  }

  function renderTodo() {
    renderOpciones();
    renderCuenta();
    if (reales) renderReales();
    else renderInicio();
    renderFavoritos();
    renderAlertas();
    renderCarrito();
    renderPerfil();
  }

  /* ---------- Ficha de producto ---------- */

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

  /* ---------- Carrito (requiere sesión) ---------- */

  var carritoSheet = document.createElement('div');
  carritoSheet.className = 'sheet';
  carritoSheet.id = 'sheet-carrito';
  carritoSheet.innerHTML =
    '<div class="sheet-fondo" data-cerrar-carrito></div>' +
    '<div class="sheet-panel" id="carrito-panel" role="dialog" aria-modal="true" aria-label="Carrito"></div>';
  document.body.appendChild(carritoSheet);
  var trampaCarrito = Producto.crearTrampaFoco($('#carrito-panel'), {
    botonCerrar: null,
    alCerrar: function () {
      document.body.style.overflow = '';
    },
  });

  /** Acción que quedó pendiente de iniciar sesión (comprar, agregar…). */
  var intencionPendiente = null;

  function unidadesCarrito() {
    return estado.carrito.reduce(function (total, item) {
      return total + item.cantidad;
    }, 0);
  }

  function totalCarrito() {
    return estado.carrito.reduce(function (total, item) {
      return total + item.precio * item.cantidad;
    }, 0);
  }

  /** Devuelve true si hay sesión; si no, guarda la intención y abre el login. */
  function requiereSesion(accion, mensaje) {
    if (estado.sesion) return true;
    intencionPendiente = accion;
    avisar(mensaje || 'Inicia sesión para continuar.');
    cerrarFicha();
    abrirAuth('login');
    return false;
  }

  function retomarIntencion() {
    var accion = intencionPendiente;
    intencionPendiente = null;
    if (typeof accion === 'function') setTimeout(accion, 220);
  }

  function agregarItemCarrito(nuevo) {
    var existente = null;
    for (var i = 0; i < estado.carrito.length; i++) {
      if (estado.carrito[i].productoId === nuevo.productoId && estado.carrito[i].t === nuevo.t) existente = estado.carrito[i];
    }
    if (existente) existente.cantidad += 1;
    else estado.carrito.push(nuevo);
    persistir();
    renderCarrito();
    avisar((nuevo.nombre || 'Producto') + ' en el carrito.');
  }

  function agregarAlCarrito(id, tienda) {
    var ofertaReal = realPorId(id);
    if (ofertaReal) {
      if (!requiereSesion(function () {
        agregarAlCarrito(id, tienda);
      }, 'Inicia sesión para agregar al carrito.')) return;
      var resumen = resumenReal(ofertaReal);
      agregarItemCarrito({
        productoId: id,
        t: resumen.tienda,
        precio: resumen.precio,
        cantidad: 1,
        nombre: resumen.titulo,
        imagen: resumen.imagen,
        enlace: resumen.enlace,
      });
      return;
    }

    var producto = Estado.porId(Datos.PRODUCTOS, id);
    if (!producto) return;
    if (!requiereSesion(function () {
      agregarAlCarrito(id, tienda);
    }, 'Inicia sesión para agregar al carrito.')) return;

    var ofertas = Estado.ordenadas(producto);
    var elegida = null;
    for (var i = 0; i < ofertas.length; i++) {
      if (ofertas[i].t === tienda) elegida = ofertas[i];
    }
    if (!elegida) elegida = Estado.mejor(producto);

    var existente = null;
    for (var j = 0; j < estado.carrito.length; j++) {
      if (estado.carrito[j].productoId === id && estado.carrito[j].t === elegida.t) existente = estado.carrito[j];
    }
    if (existente) {
      existente.cantidad += 1;
    } else {
      estado.carrito.push({ productoId: id, t: elegida.t, precio: elegida.precio, cantidad: 1 });
    }
    persistir();
    renderCarrito();
    avisar(producto.nombre + ' en el carrito.');
  }

  function comprar(id, tienda) {
    var producto = Estado.porId(Datos.PRODUCTOS, id);
    if (!producto) return;
    if (!requiereSesion(function () {
      comprar(id, tienda);
    }, 'Inicia sesión para comprar.')) return;

    var ofertas = Estado.ordenadas(producto);
    var elegida = null;
    for (var i = 0; i < ofertas.length; i++) {
      if (ofertas[i].t === tienda) elegida = ofertas[i];
    }
    if (!elegida) elegida = Estado.mejor(producto);
    var nombreTienda = Datos.TIENDAS[elegida.t] ? Datos.TIENDAS[elegida.t].nombre : elegida.t;
    avisar('Compra de ejemplo en ' + nombreTienda + ' por ' + Util.pesos(elegida.precio) + '.');
    cerrarFicha();
  }

  function renderCarrito() {
    var numero = $('#carrito-num');
    var unidades = unidadesCarrito();
    if (numero) {
      numero.textContent = String(unidades);
      numero.hidden = unidades === 0;
    }
    if (carritoSheet.classList.contains('abierto')) renderCarritoPanel();
  }

  function cambiarCantidad(productoId, tienda, delta) {
    estado.carrito = estado.carrito
      .map(function (item) {
        if (item.productoId === productoId && item.t === tienda) {
          item.cantidad = Math.max(0, item.cantidad + delta);
        }
        return item;
      })
      .filter(function (item) {
        return item.cantidad > 0;
      });
    persistir();
    renderCarrito();
  }

  function renderCarritoPanel() {
    var panel = $('#carrito-panel');
    var filas = estado.carrito.map(function (item) {
      var producto = Estado.porId(Datos.PRODUCTOS, item.productoId);
      var nombre = item.nombre || (producto ? producto.nombre : '');
      var imagen = item.imagen || (producto ? producto.img : '');
      if (!nombre) return '';
      var tienda = Datos.TIENDAS[item.t] ? Datos.TIENDAS[item.t].nombre : item.t;
      return '<div class="carrito-item">' +
        '<img src="' + esc(imagen) + '" alt="" loading="lazy">' +
        '<div class="info"><b>' + esc(nombre) + '</b><small>' + esc(tienda) + '</small>' +
        '<div class="carrito-cant">' +
        '<button type="button" data-cant-menos="' + esc(item.productoId) + '" data-tienda="' + esc(item.t) + '" aria-label="Quitar uno">−</button>' +
        '<span>' + item.cantidad + '</span>' +
        '<button type="button" data-cant-mas="' + esc(item.productoId) + '" data-tienda="' + esc(item.t) + '" aria-label="Agregar uno">+</button>' +
        '</div></div>' +
        '<span class="precio">' + esc(Util.pesos(item.precio * item.cantidad)) + '</span>' +
        '<button class="icono-mini" type="button" data-quitar-item="' + esc(item.productoId) + '" data-tienda="' + esc(item.t) + '" aria-label="Quitar del carrito" data-icono="x"></button>' +
        '</div>';
    }).join('');

    panel.innerHTML =
      '<div class="sheet-cuerpo">' +
      '<div class="carrito-cab"><h2>Tu carrito</h2><span>' + unidadesCarrito() + ' artículo' + (unidadesCarrito() === 1 ? '' : 's') + '</span></div>' +
      (estado.carrito.length
        ? '<div class="carrito-lista">' + filas + '</div>' +
          '<div class="carrito-total"><span>Total estimado</span><strong>' + esc(Util.pesos(totalCarrito())) + '</strong></div>' +
          '<button class="btn btn-amarillo btn-bloque" id="carrito-pagar" type="button">Finalizar compra</button>' +
          '<p class="nota">Precios de ejemplo. Esta demo no procesa pagos.</p>'
        : '<div class="vacio"><div class="vacio-icono" data-icono="cart"></div><p>Tu carrito está vacío. Abre un producto y agrégalo.</p></div>' +
          '<button class="btn btn-fantasma btn-bloque" id="carrito-seguir" type="button">Seguir buscando</button>') +
      '</div>';

    Iconos.pintar(panel);
    Componentes.engancharImagenes(panel);
  }

  function abrirCarrito() {
    renderCarritoPanel();
    carritoSheet.classList.add('abierto');
    document.body.style.overflow = 'hidden';
    trampaCarrito.abrir();
  }

  function cerrarCarrito() {
    if (!carritoSheet.classList.contains('abierto')) return;
    trampaCarrito.cerrar();
    carritoSheet.classList.remove('abierto');
    document.body.style.overflow = '';
  }

  function grafica(puntos) {
    var min = Math.min.apply(null, puntos);
    var max = Math.max.apply(null, puntos);
    var rango = max - min || 1;
    var coords = puntos.map(function (valor, i) {
      var x = (i / (puntos.length - 1)) * 300;
      var y = 110 - ((valor - min) / rango) * 96;
      return x.toFixed(1) + ',' + y.toFixed(1);
    }).join(' ');
    return '<svg viewBox="0 0 300 120" role="img" aria-label="Historial de 30 días"><polyline fill="none" stroke="var(--amarillo-hondo)" stroke-width="3" points="' + coords + '"/></svg>';
  }

  function abrirFicha(id) {
    var producto = Estado.porId(Datos.PRODUCTOS, id);
    if (!producto) return;
    var mejor = Estado.mejor(producto);
    var ahorro = Estado.ahorroPct(producto);
    var historial = Estado.historial(producto);
    var delta = Math.round(((historial[0] - mejor.precio) / historial[0]) * 100);
    var ofertas = Estado.ordenadas(producto).map(function (oferta) {
      var esMejor = oferta === mejor;
      return '<div class="fila-tienda' + (esMejor ? ' mejor' : '') + '">' +
        '<span class="ico" data-icono="' + esc(Datos.TIENDAS[oferta.t].icono) + '"></span>' +
        '<div class="datos"><b>' + esc(Datos.TIENDAS[oferta.t].nombre) + '</b><small>' + esc(Util.hace(oferta.hace)) + (oferta.envio ? ' · envío ' + esc(Util.pesos(oferta.envio)) : ' · envío gratis') + '</small></div>' +
        '<div class="costo"><strong>' + esc(Util.pesos(oferta.precio)) + '</strong>' + (esMejor ? '<em>MEJOR PRECIO</em>' : '') + '</div>' +
        '<button class="btn-tienda' + (esMejor ? ' mejor' : '') + '" type="button" data-comprar="' + esc(producto.id) + '" data-tienda="' + esc(oferta.t) + '">Comprar<span class="ico" data-icono="flecha"></span></button>' +
        '</div>';
    }).join('');

    var esFav = Cuentas.esFavorito(estado.favoritos, id);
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
      '<button class="accion-pill' + (esFav ? ' activa' : '') + '" id="ficha-fav" type="button"><span class="ico" data-icono="heart"></span>Guardar</button>' +
      '<button class="accion-pill" id="ficha-compartir" type="button"><span class="ico" data-icono="share"></span>Compartir</button>' +
      '</div></div>' +
      '<h2>' + esc(producto.nombre) + '</h2><p class="sheet-desc">' + esc(producto.desc) + '</p>' +
      '<div class="mejor-precio"><div class="arriba"><span class="mini">MEJOR PRECIO HOY</span>' +
      (ahorro ? '<span class="ahorro-mini">−' + ahorro + '% vs. la más cara</span>' : '') + '</div>' +
      '<div class="monto"><strong>' + esc(Util.pesos(mejor.precio)) + '</strong><span>en ' + esc(Datos.TIENDAS[mejor.t].nombre) + '</span></div>' +
      '<div class="pie">' + esc(Util.hace(mejor.hace)) + '</div></div>' +
      '<div class="acciones-compra">' +
      '<button class="btn btn-amarillo btn-bloque" id="ficha-carrito" type="button"><span class="ico" data-icono="cart"></span>Agregar al carrito</button>' +
      '</div>' +
      '<div class="bloque"><h3>Ofertas comparadas</h3>' + ofertas + '</div>' +
      '<div class="bloque"><div class="grafica-cab"><strong>Historial de 30 días</strong><span class="' + (delta >= 0 ? 'baja' : 'sube') + '">' + (delta >= 0 ? '−' : '+') + Math.abs(delta) + '%</span></div>' +
      '<div class="grafica">' + grafica(historial) + '<div class="leyenda"><span>Hace 30 días</span><span>Hoy</span></div></div>' +
      '<p class="nota-precios"><span class="ico" data-icono="alerta"></span> Precios de ejemplo con fines de demostración.</p></div>' +
      '<div class="bloque alerta-form"><h3><span class="ico" data-icono="bell"></span> Alerta de precio</h3>' +
      '<p>Avisamos cuando el precio baje de tu monto objetivo.</p>' +
      '<label class="campo"><span>Precio objetivo (MXN)</span><input id="alerta-objetivo" type="number" min="1" step="1" placeholder="Ej. 1000"></label>' +
      '<button class="btn btn-amarillo btn-bloque" id="ficha-alerta" type="button">Crear alerta</button>' +
      '<p class="nota">Solo se guarda en este dispositivo.</p></div></div>';
    Iconos.pintar($('#sheet-panel'));
    Componentes.engancharImagenes($('#sheet-panel'));

    sheet.classList.add('abierto');
    document.body.style.overflow = 'hidden';
    trampaFicha.abrir();

    $('#ficha-cerrar').addEventListener('click', cerrarFicha);
    $('[data-cerrar-ficha]', sheet).addEventListener('click', cerrarFicha);
    $('#ficha-fav').addEventListener('click', function () {
      estado.favoritos = Cuentas.alternarFavorito(estado.favoritos, id);
      persistir();
      renderTodo();
      avisar(Cuentas.esFavorito(estado.favoritos, id) ? 'Guardado en favoritos.' : 'Quitado de favoritos.');
      cerrarFicha();
    });
    $('#ficha-alerta').addEventListener('click', function () {
      var valor = Number($('#alerta-objetivo').value);
      if (!valor || valor <= 0) {
        avisar('Escribe un monto objetivo válido.');
        return;
      }
      var objetivo = Math.round(valor * 100);
      if (Cuentas.existeAlerta(estado.alertas, id, objetivo)) {
        avisar('Ya tienes una alerta con ese monto.');
        return;
      }
      estado.alertas = Cuentas.agregarAlerta(estado.alertas, {
        id: 'a-' + Date.now(),
        productoId: id,
        objetivo: objetivo,
        creada: new Date().toISOString(),
      });
      persistir();
      renderTodo();
      avisar('Alerta creada.');
      cerrarFicha();
    });
    $('#ficha-compartir').addEventListener('click', function () {
      var texto = producto.nombre + ': ' + Util.pesos(mejor.precio) + ' en ' + Datos.TIENDAS[mejor.t].nombre;
      if (W.navigator.share) {
        W.navigator.share({ title: 'Cazaofertas', text: texto }).catch(function () {});
      } else if (W.navigator.clipboard) {
        W.navigator.clipboard.writeText(texto).then(function () {
          avisar('Comparación copiada al portapapeles.');
        });
      } else {
        avisar(texto);
      }
    });
    $('#ficha-carrito').addEventListener('click', function () {
      agregarAlCarrito(id);
    });
    Array.prototype.forEach.call($('#sheet-panel').querySelectorAll('[data-comprar]'), function (boton) {
      boton.addEventListener('click', function () {
        comprar(id, boton.dataset.tienda);
      });
    });
  }

  function alternarFavReal(id) {
    var oferta = realPorId(id);
    estado.favoritos = Cuentas.alternarFavorito(estado.favoritos, id);
    if (Cuentas.esFavorito(estado.favoritos, id) && oferta) estado.favDatos[id] = resumenReal(oferta);
    else delete estado.favDatos[id];
    persistir();
    renderTodo();
    avisar(Cuentas.esFavorito(estado.favoritos, id) ? 'Guardado en favoritos.' : 'Quitado de favoritos.');
  }

  function abrirFichaReal(id) {
    var oferta = realPorId(id) || estado.favDatos[id] || null;
    if (!oferta) return;
    var titulo = oferta.titulo || oferta.nombre || 'Oferta';
    var tienda = oferta.tienda || 'Tienda';
    var precio = oferta.precioCentavos || oferta.precio || 0;
    var enlace = oferta.enlace || '';
    var imagen = oferta.imagen || '';
    if (imagen && imagen.indexOf('http') === 0) imagen = W.CazaOfertas.imagenProxy(imagen);
    var pct = oferta.descuentoPct || null;
    var antes = oferta.precioAntesCentavos || null;
    var minutos = oferta.fecha || oferta.actualizadoEn ? minutosDe(oferta) : null;
    var fav = Cuentas.esFavorito(estado.favoritos, id);

    $('#sheet-panel').innerHTML =
      '<div class="sheet-hero">' +
      (imagen ? '<img src="' + esc(imagen) + '" alt="' + esc(titulo) + '" referrerpolicy="no-referrer" decoding="async">' : '') +
      (pct ? '<span class="sheet-sello">−' + pct + '%</span>' : '') +
      '<button class="sheet-cerrar" id="ficha-cerrar" type="button" aria-label="Cerrar ficha" data-icono="x"></button>' +
      '</div>' +
      '<div class="sheet-cuerpo">' +
      '<div class="sheet-fila">' +
      '<div class="chips-mini"><span>' + esc(oferta.categoria || 'Oferta') + '</span><span>' + esc(tienda) + '</span></div>' +
      '<div class="sheet-botones">' +
      '<button class="accion-pill' + (fav ? ' activa' : '') + '" id="ficha-fav" type="button"><span class="ico" data-icono="heart"></span>Guardar</button>' +
      '<button class="accion-pill" id="ficha-compartir" type="button"><span class="ico" data-icono="share"></span>Compartir</button>' +
      '</div></div>' +
      '<h2>' + esc(titulo) + '</h2>' +
      (oferta.descripcion ? '<p class="sheet-desc">' + esc(oferta.descripcion) + '</p>' : '') +
      '<div class="mejor-precio"><div class="arriba"><span class="mini">PRECIO DE LA OFERTA</span>' +
      (pct ? '<span class="ahorro-mini">−' + pct + '%</span>' : '') + '</div>' +
      '<div class="monto"><strong>' + esc(Util.pesos(precio)) + '</strong><span>en ' + esc(tienda) + '</span></div>' +
      '<div class="pie">' + (antes ? 'antes ' + esc(Util.pesos(antes)) + ' · ' : '') + (minutos == null ? 'publicada hoy' : esc(Util.hace(minutos))) + '</div></div>' +
      '<div class="acciones-compra">' +
      (enlace ? '<a class="btn btn-amarillo btn-bloque" id="ficha-ir" href="' + esc(enlace) + '" target="_blank" rel="noopener"><span class="ico" data-icono="flecha"></span>Ver oferta y comprar</a>' : '') +
      '<button class="btn btn-fantasma btn-bloque" id="ficha-carrito" type="button"><span class="ico" data-icono="cart"></span>Agregar al carrito</button>' +
      '</div>' +
      '<div class="bloque alerta-form"><h3><span class="ico" data-icono="bell"></span> Alerta de precio</h3>' +
      '<p>Avisamos cuando el precio baje de tu monto objetivo.</p>' +
      '<label class="campo"><span>Precio objetivo (MXN)</span><input id="alerta-objetivo" type="number" min="1" step="1" placeholder="Ej. 1000"></label>' +
      '<button class="btn btn-amarillo btn-bloque" id="ficha-alerta" type="button">Crear alerta</button>' +
      '<p class="nota">Solo se guarda en este dispositivo.</p></div>' +
      '<p class="nota-precios"><span class="ico" data-icono="alerta"></span> La oferta abre en Promodescuentos, donde está el enlace directo a ' + esc(tienda) + '.</p>' +
      '</div>';

    Iconos.pintar($('#sheet-panel'));
    Componentes.engancharImagenes($('#sheet-panel'));
    sheet.classList.add('abierto');
    document.body.style.overflow = 'hidden';
    trampaFicha.abrir();

    $('#ficha-cerrar').addEventListener('click', cerrarFicha);
    $('[data-cerrar-ficha]', sheet).addEventListener('click', cerrarFicha);
    $('#ficha-fav').addEventListener('click', function () {
      estado.favoritos = Cuentas.alternarFavorito(estado.favoritos, id);
      if (Cuentas.esFavorito(estado.favoritos, id)) estado.favDatos[id] = resumenReal(oferta);
      else delete estado.favDatos[id];
      persistir();
      renderTodo();
      avisar(Cuentas.esFavorito(estado.favoritos, id) ? 'Guardado en favoritos.' : 'Quitado de favoritos.');
      cerrarFicha();
    });
    $('#ficha-compartir').addEventListener('click', function () {
      var texto = titulo + ': ' + Util.pesos(precio) + ' en ' + tienda + (enlace ? ' — ' + enlace : '');
      if (W.navigator.share) {
        W.navigator.share({ title: 'Cazaofertas', text: texto }).catch(function () {});
      } else if (W.navigator.clipboard) {
        W.navigator.clipboard.writeText(texto).then(function () { avisar('Oferta copiada al portapapeles.'); });
      } else {
        avisar(texto);
      }
    });
    $('#ficha-carrito').addEventListener('click', function () {
      agregarAlCarrito(id, tienda);
    });
    $('#ficha-alerta').addEventListener('click', function () {
      var valor = Number($('#alerta-objetivo').value);
      if (!valor || valor <= 0) {
        avisar('Escribe un monto objetivo válido.');
        return;
      }
      var objetivo = Math.round(valor * 100);
      estado.alertas = Cuentas.agregarAlerta(estado.alertas, {
        id: 'a-' + Date.now(),
        productoId: id,
        objetivo: objetivo,
        creada: new Date().toISOString(),
        nombre: titulo,
        imagen: imagen,
        tienda: tienda,
        enlace: enlace,
        precio: precio,
      });
      persistir();
      renderTodo();
      avisar('Alerta creada.');
      cerrarFicha();
    });
  }

  function cerrarFicha() {
    if (!sheet.classList.contains('abierto')) return;
    trampaFicha.cerrar();
    sheet.classList.remove('abierto');
  }

  $('#grid-productos').addEventListener('click', function (evento) {
    var fav = evento.target.closest('[data-fav]');
    if (fav) {
      evento.stopPropagation();
      estado.favoritos = Cuentas.alternarFavorito(estado.favoritos, fav.dataset.fav);
      persistir();
      renderTodo();
      avisar(Cuentas.esFavorito(estado.favoritos, fav.dataset.fav) ? 'Guardado en favoritos.' : 'Quitado de favoritos.');
      return;
    }
    var tarjeta = evento.target.closest('[data-producto]');
    if (tarjeta) abrirFicha(tarjeta.dataset.producto);
  });
  $('#grid-productos').addEventListener('keydown', function (evento) {
    if (evento.key !== 'Enter' && evento.key !== ' ') return;
    var tarjeta = evento.target.closest('[data-producto]');
    if (tarjeta && evento.target === tarjeta) {
      evento.preventDefault();
      abrirFicha(tarjeta.dataset.producto);
    }
  });
  $('#reales-grid').addEventListener('click', function (evento) {
    var fav = evento.target.closest('[data-fav-real]');
    if (fav) {
      evento.stopPropagation();
      alternarFavReal(fav.dataset.favReal);
      return;
    }
    var tarjeta = evento.target.closest('[data-real]');
    if (tarjeta) abrirFichaReal(tarjeta.dataset.real);
  });
  $('#reales-grid').addEventListener('keydown', function (evento) {
    if (evento.key !== 'Enter' && evento.key !== ' ') return;
    var tarjeta = evento.target.closest('[data-real]');
    if (tarjeta && evento.target === tarjeta) {
      evento.preventDefault();
      abrirFichaReal(tarjeta.dataset.real);
    }
  });

  $('#lista-favoritos').addEventListener('click', function (evento) {
    var verReal = evento.target.closest('[data-ver-real]');
    if (verReal) return abrirFichaReal(verReal.dataset.verReal);
    var ver = evento.target.closest('[data-ver]');
    if (ver) return abrirFicha(ver.dataset.ver);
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
      estado.alertas = Cuentas.eliminarAlerta(estado.alertas, borrar.dataset.alertaBorrar);
      persistir();
      renderAlertas();
      avisar('Alerta eliminada.');
    }
  });

  /* ---------- Navegación ---------- */

  function cambiarVista(nombre) {
    function aplicar() {
      estado.vista = nombre;
      Array.prototype.forEach.call(document.querySelectorAll('.vista'), function (seccion) {
        var activa = seccion.id === 'vista-' + nombre;
        seccion.classList.toggle('activa', activa);
        seccion.hidden = !activa;
      });
      Array.prototype.forEach.call($('#tabbar').querySelectorAll('[data-vista]'), function (tab) {
        tab.classList.toggle('activa', tab.dataset.vista === nombre);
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
  $('#tabbar').addEventListener('click', function (evento) {
    var tab = evento.target.closest('[data-vista]');
    if (!tab) return;
    if (tab.dataset.vista === 'perfil' && !estado.sesion) {
      intencionPendiente = function () {
        cambiarVista('perfil');
      };
      abrirAuth('login');
      return;
    }
    cambiarVista(tab.dataset.vista);
  });
  $('#btn-avatar').addEventListener('click', function () {
    if (estado.sesion) cambiarVista('perfil');
    else abrirAuth('login');
  });

  /* ---------- Carrito ---------- */

  $('#btn-carrito').addEventListener('click', abrirCarrito);
  carritoSheet.querySelector('[data-cerrar-carrito]').addEventListener('click', cerrarCarrito);
  $('#carrito-panel').addEventListener('click', function (evento) {
    var mas = evento.target.closest('[data-cant-mas]');
    if (mas) {
      cambiarCantidad(mas.dataset.cantMas, mas.dataset.tienda, 1);
      return;
    }
    var menos = evento.target.closest('[data-cant-menos]');
    if (menos) {
      cambiarCantidad(menos.dataset.cantMenos, menos.dataset.tienda, -1);
      return;
    }
    var quitar = evento.target.closest('[data-quitar-item]');
    if (quitar) {
      estado.carrito = estado.carrito.filter(function (item) {
        return !(item.productoId === quitar.dataset.quitarItem && item.t === quitar.dataset.tienda);
      });
      persistir();
      renderCarrito();
      return;
    }
    if (evento.target.closest('#carrito-pagar')) {
      estado.carrito = [];
      persistir();
      renderCarrito();
      cerrarCarrito();
      avisar('Compra de ejemplo completada. Gracias.');
      return;
    }
    if (evento.target.closest('#carrito-seguir')) {
      cerrarCarrito();
      cambiarVista('inicio');
    }
  });

  /* ---------- Acceso (demostración local) ---------- */

  var auth = $('#auth');
  var authCard = $('#auth-card');
  authCard.insertAdjacentHTML(
    'beforeend',
    '<div class="auth-pane" id="auth-pane">' +
    '<div class="auth-top"><span class="auth-logo">Caza<span>ofertas</span></span>' +
    '<button class="auth-close" id="auth-cerrar" type="button" aria-label="Cerrar acceso" data-icono="x"></button></div>' +
    '<div class="auth-scroll">' +
    '<h2 class="auth-greeting">Buenas decisiones<br>empiezan aquí.</h2>' +
    '<p class="auth-sub">Guarda tus productos y alertas. Esta web usa una sesión local de demostración.</p>' +
    '<div class="auth-tabs"><span class="auth-pill" id="auth-pill"></span>' +
    '<button id="tab-login" class="on" type="button">Iniciar sesión</button><button id="tab-registro" type="button">Crear cuenta</button></div>' +
    '<form class="auth-form" id="form-login" novalidate>' +
    '<label class="campo-auth"><span>Correo</span><input id="login-correo" type="email" autocomplete="email" placeholder="tu@correo.com"></label>' +
    '<label class="campo-auth"><span>Contraseña</span><input id="login-pass" type="password" autocomplete="current-password" placeholder="Mínimo 6 caracteres"></label>' +
    '<p class="auth-err" id="login-err" hidden></p>' +
    '<button class="btn btn-amarillo auth-submit" type="submit">Entrar</button>' +
    '<button class="auth-link" id="ir-registro" type="button">¿No tienes cuenta? Crea una</button>' +
    '</form>' +
    '<form class="auth-form" id="form-registro" hidden novalidate>' +
    '<label class="campo-auth"><span>Nombre</span><input id="reg-nombre" type="text" autocomplete="name" placeholder="Tu nombre"></label>' +
    '<label class="campo-auth"><span>Correo</span><input id="reg-correo" type="email" autocomplete="email" placeholder="tu@correo.com"></label>' +
    '<label class="campo-auth"><span>Contraseña</span><input id="reg-pass" type="password" autocomplete="new-password" placeholder="Mínimo 6 caracteres"></label>' +
    '<p class="auth-err" id="reg-err" hidden></p>' +
    '<button class="btn btn-amarillo auth-submit" type="submit">Crear cuenta</button>' +
    '<button class="auth-link" id="ir-login" type="button">Ya tengo cuenta</button>' +
    '</form>' +
    '<button class="auth-skip" id="auth-omitir" type="button">Seguir sin sesión</button>' +
    '</div></div>'
  );
  Iconos.pintar(authCard);
  var trampaAuth = Producto.crearTrampaFoco($('#auth-pane'), {
    botonCerrar: $('#auth-cerrar'),
    alCerrar: function () {
      document.body.style.overflow = '';
    },
  });

  function modoAuth(modo) {
    var registro = modo === 'registro';
    $('#form-login').hidden = registro;
    $('#form-registro').hidden = !registro;
    $('#tab-login').classList.toggle('on', !registro);
    $('#tab-registro').classList.toggle('on', registro);
    $('#auth-pill').style.transform = registro ? 'translateX(100%)' : '';
    $('#login-err').hidden = true;
    $('#reg-err').hidden = true;
  }

  function abrirAuth(modo) {
    modoAuth(modo);
    auth.classList.add('abierto');
    auth.setAttribute('aria-hidden', 'false');
    document.body.style.overflow = 'hidden';
    trampaAuth.abrir();
  }
  function cerrarAuth() {
    if (!auth.classList.contains('abierto')) return;
    trampaAuth.cerrar();
    auth.classList.remove('abierto');
    auth.setAttribute('aria-hidden', 'true');
    document.body.style.overflow = '';
  }

  function cancelarAuth() {
    intencionPendiente = null;
    cerrarAuth();
  }
  $('#auth-cerrar').addEventListener('click', cancelarAuth);
  auth.querySelector('.auth-bg').addEventListener('click', cancelarAuth);
  $('#auth-omitir').addEventListener('click', cancelarAuth);
  $('#tab-login').addEventListener('click', function () {
    modoAuth('login');
  });
  $('#tab-registro').addEventListener('click', function () {
    modoAuth('registro');
  });
  $('#ir-registro').addEventListener('click', function () {
    modoAuth('registro');
  });
  $('#ir-login').addEventListener('click', function () {
    modoAuth('login');
  });

  function validarCorreo(correo) {
    return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo);
  }
  $('#form-login').addEventListener('submit', function (evento) {
    evento.preventDefault();
    var correo = $('#login-correo').value.trim();
    var pass = $('#login-pass').value;
    var error = $('#login-err');
    if (!validarCorreo(correo)) {
      error.textContent = 'Escribe un correo válido.';
      error.hidden = false;
      return;
    }
    if (pass.length < 6) {
      error.textContent = 'La contraseña debe tener al menos 6 caracteres.';
      error.hidden = false;
      return;
    }
    estado.sesion = { correo: correo, nombre: correo.split('@')[0] };
    persistir();
    cerrarAuth();
    renderPerfil();
    renderCuenta();
    avisar('Sesión iniciada.');
    retomarIntencion();
  });
  $('#form-registro').addEventListener('submit', function (evento) {
    evento.preventDefault();
    var nombre = $('#reg-nombre').value.trim();
    var correo = $('#reg-correo').value.trim();
    var pass = $('#reg-pass').value;
    var error = $('#reg-err');
    if (nombre.length < 2) {
      error.textContent = 'Escribe tu nombre (mínimo 2 letras).';
      error.hidden = false;
      return;
    }
    if (!validarCorreo(correo)) {
      error.textContent = 'Escribe un correo válido.';
      error.hidden = false;
      return;
    }
    if (pass.length < 6) {
      error.textContent = 'La contraseña debe tener al menos 6 caracteres.';
      error.hidden = false;
      return;
    }
    estado.sesion = { correo: correo, nombre: nombre };
    persistir();
    cerrarAuth();
    renderPerfil();
    renderCuenta();
    avisar('Cuenta creada.');
    retomarIntencion();
  });

  Navegacion.crearEscape({
    carrito: {
      estaAbierta: function () {
        return carritoSheet.classList.contains('abierto');
      },
      cerrar: cerrarCarrito,
    },
    ficha: {
      estaAbierta: function () {
        return sheet.classList.contains('abierto');
      },
      cerrar: cerrarFicha,
    },
    filtros: {
      estaAbierta: function () {
        return panel.classList.contains('abierto');
      },
      cerrar: cerrarPanel,
    },
    login: {
      estaAbierta: function () {
        return auth.classList.contains('abierto');
      },
      cerrar: cancelarAuth,
    },
  });

  renderTodo();
  cargarOfertasReales();
})();
