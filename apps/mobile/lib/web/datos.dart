// Datos y estado de CazaApp: catálogo de ofertas + sesión nativa (S1) y
// sincronización de Guardados (favoritos/{id}) y Alertas (alertas/{uid}_0..49)
// en Cloud Firestore (D-10, H-03, H-04, C-18, C-21).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../alertas/alerta_guardada.dart';
import '../alertas/repositorio_alertas.dart';
import '../core/validacion.dart';
import '../favoritos/favorito_guardado.dart';
import '../favoritos/repositorio_favoritos.dart';
import '../notificaciones/servicio_avisos_push.dart';
import '../nube/repositorio_ofertas_nube.dart';
import '../sesion/auth_repository.dart';
import '../sesion/usuario_sesion.dart';

class Tienda {
  const Tienda(this.nombre, this.icono);
  final String nombre;
  final String icono;
}

class Oferta {
  const Oferta({
    required this.t,
    required this.precio,
    this.envio = 0,
    this.hace = 0,
    this.sinEnvio = false,
  });

  final String t;
  final int precio;
  final int envio;
  final int hace;
  final bool sinEnvio;
}

class Producto {
  const Producto({
    required this.id,
    required this.nombre,
    required this.marca,
    required this.categoria,
    required this.desc,
    required this.img,
    required this.ofertas,
    this.enlace = '',
    this.clave = '',
  });

  final String id;
  final String nombre;
  final String marca;
  final String categoria;
  final String desc;
  final String img;
  final List<Oferta> ofertas;
  final String enlace;
  final String clave;

  bool get esReal => enlace.isNotEmpty;

  List<Oferta> get ordenadas =>
      [...ofertas]..sort((a, b) => a.precio.compareTo(b.precio));
  Oferta get mejor => ordenadas.first;
  int get precioMin => mejor.precio;
  int get precioMax => ordenadas.last.precio;

  int get ahorroPct {
    final max = precioMax;
    if (max == 0) return 0;
    return (((max - precioMin) / max) * 100).round();
  }

  /// Serie determinista de 30 días, respaldo visual del catálogo local.
  List<double> historial({int dias = 30}) {
    var semilla = 0;
    for (final c in id.codeUnits) {
      semilla = (semilla * 31 + c) % 100000;
    }
    final valores = <double>[];
    for (var i = 0; i < dias; i++) {
      semilla = (semilla * 9301 + 49297) % 233280;
      final ruido = semilla / 233280;
      final base = precioMin + (precioMax - precioMin) * 0.9;
      final valor = base * (0.92 + ruido * 0.16);
      valores.add(valor);
    }
    valores[dias - 1] = precioMin.toDouble();
    return valores;
  }
}

/// Favorito en Firestore junto con su ficha del catálogo actual (si coincide).
class ItemGuardado {
  const ItemGuardado({required this.favorito, this.producto});

  final FavoritoGuardado favorito;
  final Producto? producto;

  String get nombre => producto?.nombre ?? favorito.producto;
  String get tienda => favorito.tienda;
  int get precioCentavos => producto?.precioMin ?? favorito.precioCentavos;
  String get img => producto?.img ?? '';
}

/// Utilidades de formato idénticas a js/util.js.
abstract final class Formato {
  static String pesos(int centavos) {
    final enteros = (centavos / 100).round();
    final texto = enteros.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < texto.length; i++) {
      if (i > 0 && (texto.length - i) % 3 == 0) buffer.write(',');
      buffer.write(texto[i]);
    }
    return '\$$buffer';
  }

  static String hace(int minutos) {
    if (minutos < 60) return 'hace $minutos min';
    if (minutos < 1440) return 'hace ${minutos ~/ 60} h';
    final dias = minutos ~/ 1440;
    return 'hace $dias ${dias == 1 ? 'día' : 'días'}';
  }

  static const _acentos = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  static const _planos = 'aaaaaeeeeiiiiooooouuuunc';

  static String normalizar(String texto) {
    var r = texto.toLowerCase();
    for (var i = 0; i < _acentos.length; i++) {
      r = r.replaceAll(_acentos[i], _planos[i]);
    }
    return r.trim();
  }
}

/// Descarga un texto https (ofertas e historial publicados). Devuelve null si
/// falla, tarda más de 8 s, no responde 200 o pesa más de 3 MB.
Future<String?> descargarTextoHttps(Uri url) async {
  if (url.scheme != 'https') return null;
  try {
    final respuesta = await http.get(
      url,
      headers: const {'accept': 'application/json'},
    ).timeout(const Duration(seconds: 8));
    if (respuesta.statusCode != 200) return null;
    if (respuesta.bodyBytes.length > 3 * 1024 * 1024) return null;
    return utf8.decode(respuesta.bodyBytes);
  } catch (_) {
    return null;
  }
}

/// Catálogo + estado de sesión, guardados y alertas en Cloud Firestore.
class CazaEstado extends ChangeNotifier {
  CazaEstado._({
    required SharedPreferences prefs,
    required this.authRepository,
    required this.repositorioFavoritos,
    required this.repositorioAlertas,
    this.avisos,
    Future<String?> Function(Uri url)? descargar,
  })  : _prefs = prefs,
        _descargar = descargar ?? descargarTextoHttps;

  /// Ofertas del día e historial de precios que publica el cron cada 30
  /// minutos (los mismos archivos que lee la web y el servidor). Los de
  /// `assets/datos/` solo son el respaldo sin red.
  static const urlOfertas =
      'https://dmi-2026.github.io/offer-tracker/datos/ofertas.json';
  static const urlHistorial =
      'https://dmi-2026.github.io/offer-tracker/datos/historial.json';

  final Future<String?> Function(Uri url) _descargar;

  /// Clave heredada de v1.0.1 local: se migra al iniciar sesión y se borra
  /// para no dejar tokens ni listas locales desincronizadas (S1, D-10).
  static const _claveLegada = 'cazaofertas.v1';

  /// Mismo tope de alertas por cuenta que firestore.rules y la API (C-21).
  static const int maxAlertas = 50;

  static const String mensajeVerificarAlertas =
      'Verifica tu correo en Cuenta para crear o editar alertas.';

  final SharedPreferences _prefs;
  final AuthRepository authRepository;
  final RepositorioFavoritos repositorioFavoritos;
  final RepositorioAlertas repositorioAlertas;
  final ServicioAvisosPush? avisos;
  final Uuid _uuid = const Uuid();

  final Map<String, Tienda> tiendas = {};
  List<String> categorias = const [];
  List<Producto> _catalogoLocal = const [];
  List<Producto> catalogo = const [];
  String fuente = 'catálogo local';
  Map<String, List<double>> historialReal = {};

  String consulta = '';
  UsuarioSesion? _sesion;
  List<FavoritoGuardado> _favoritos = const [];
  List<AlertaGuardada> _alertas = const [];
  bool _cargandoNube = false;
  String? _errorNube;
  bool _disposed = false;
  StreamSubscription<UsuarioSesion?>? _suscripcionSesion;

  UsuarioSesion? get sesion => _sesion;
  bool get tieneSesion => _sesion != null;
  bool get correoVerificado => _sesion?.correoVerificado ?? false;
  List<FavoritoGuardado> get favoritos => _favoritos;
  List<AlertaGuardada> get alertas => _alertas;
  bool get cargandoNube => _cargandoNube;
  String? get errorNube => _errorNube;

  static Future<CazaEstado> cargar({
    required AuthRepository authRepository,
    required RepositorioFavoritos repositorioFavoritos,
    required RepositorioAlertas repositorioAlertas,
    ServicioAvisosPush? avisos,
    Future<String?> Function(Uri url)? descargar,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final estado = CazaEstado._(
      prefs: prefs,
      authRepository: authRepository,
      repositorioFavoritos: repositorioFavoritos,
      repositorioAlertas: repositorioAlertas,
      avisos: avisos,
      descargar: descargar,
    );
    await estado._cargarDatos();
    // Sin esperar: la app abre ya con el respaldo y se actualiza al llegar.
    unawaited(estado._refrescarEnVivo());
    await estado._iniciarEscuchaSesion();
    return estado;
  }

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_suscripcionSesion?.cancel());
    super.dispose();
  }

  Future<void> _iniciarEscuchaSesion() async {
    final primerEvento = Completer<void>();
    _suscripcionSesion = authRepository.sesion.listen(
      (usuario) async {
        await _aplicarUsuario(usuario);
        if (!primerEvento.isCompleted) primerEvento.complete();
      },
      onError: (_) {
        if (!primerEvento.isCompleted) primerEvento.complete();
      },
    );
    await primerEvento.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
  }

  Future<void> _aplicarUsuario(UsuarioSesion? usuario) async {
    final uidAnterior = _sesion?.id;
    _sesion = usuario;
    if (usuario == null) {
      _favoritos = const [];
      _alertas = const [];
      _cargandoNube = false;
      _errorNube = null;
      _notificar();
      return;
    }
    if (uidAnterior != usuario.id) {
      unawaited(avisos?.iniciarSesion(usuario.id));
      await _migrarFavoritosLegados(usuario.id);
      await recargarNube();
    } else {
      _notificar();
    }
  }

  Future<void> _migrarFavoritosLegados(String uid) async {
    final crudo = _prefs.getString(_claveLegada);
    if (crudo == null) return;
    await _prefs.remove(_claveLegada);
    try {
      final j = jsonDecode(crudo) as Map<String, Object?>;
      final ids = (j['favoritos'] as List<Object?>?) ?? const [];
      if (ids.isEmpty) return;
      final actuales = await repositorioFavoritos.listar(uid);
      final clavesActuales = actuales.map((f) => f.claveOferta).toSet();
      for (final item in ids) {
        final prod = porId('$item');
        if (prod == null) continue;
        final nombre = nombreProductoRegla(prod);
        final tienda = nombreTiendaDe(prod);
        final clave = FavoritoGuardado.clave(producto: nombre, tienda: tienda);
        if (clavesActuales.contains(clave)) continue;
        await repositorioFavoritos.guardar(
          FavoritoGuardado(
            id: _uuid.v4(),
            uid: uid,
            producto: nombre,
            tienda: tienda,
            precioCentavos: prod.precioMin,
            moneda: 'MXN',
            creado: DateTime.now().toUtc().toIso8601String(),
          ),
        );
        clavesActuales.add(clave);
      }
    } catch (_) {}
  }

  Future<void> recargarNube() async {
    final usuario = _sesion;
    if (usuario == null) return;
    _cargandoNube = true;
    _errorNube = null;
    _notificar();
    try {
      final resultados = await Future.wait<Object>([
        repositorioFavoritos.listar(usuario.id),
        repositorioAlertas.listar(usuario.id),
      ]);
      if (_sesion?.id != usuario.id) return;
      _favoritos = resultados[0] as List<FavoritoGuardado>;
      _alertas = resultados[1] as List<AlertaGuardada>;
    } catch (error) {
      _errorNube = _mensajeNube(error, 'cargar tus datos');
    } finally {
      _cargandoNube = false;
      _notificar();
    }
  }

  static Future<String> _leerTextoAsset(String ruta) async {
    final datos = await rootBundle.load(ruta);
    return utf8.decode(
      datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes),
    );
  }

  Future<void> _cargarDatos() async {
    final catalogoJson =
        jsonDecode(await _leerTextoAsset('assets/datos/catalogo.json'))
            as Map<String, Object?>;
    final jsonTiendas = catalogoJson['tiendas'] as Map<String, Object?>;
    for (final e in jsonTiendas.entries) {
      final t = e.value as Map<String, Object?>;
      tiendas[e.key] = Tienda('${t['nombre']}', '${t['icono']}');
    }
    categorias =
        (catalogoJson['categorias'] as List<Object?>).map((e) => '$e').toList();
    _catalogoLocal = (catalogoJson['productos'] as List<Object?>).map((e) {
      final p = e as Map<String, Object?>;
      return Producto(
        id: '${p['id']}',
        nombre: '${p['nombre']}',
        marca: '${p['marca']}',
        categoria: '${p['categoria']}',
        desc: '${p['desc']}',
        img: '${p['img']}',
        ofertas: (p['ofertas'] as List<Object?>).map((o) {
          final of = o as Map<String, Object?>;
          return Oferta(
            t: '${of['t']}',
            precio: (of['precio'] as num).toInt(),
            envio: ((of['envio'] as num?) ?? 0).toInt(),
            hace: ((of['hace'] as num?) ?? 0).toInt(),
          );
        }).toList(),
      );
    }).toList();

    var reales = <Producto>[];
    try {
      final ofertas =
          jsonDecode(await _leerTextoAsset('assets/datos/ofertas.json'))
              as Map<String, Object?>;
      final lista = ofertas['ofertas'] as List<Object?>;
      reales = [
        for (var i = 0; i < lista.length; i++)
          _ofertaRealAProducto(lista[i] as Map<String, Object?>, i),
      ];
    } catch (_) {
      reales = [];
    }
    catalogo = reales.isNotEmpty ? reales : _catalogoLocal;
    fuente = reales.isNotEmpty ? 'ofertas reales' : 'catálogo de ejemplo';

    try {
      final hist =
          jsonDecode(await _leerTextoAsset('assets/datos/historial.json'))
              as Map<String, Object?>;
      final series = hist['series'] as Map<String, Object?>?;
      if (series != null) {
        for (final e in series.entries) {
          final puntos = e.value as List<Object?>;
          final valores = puntos
              .map((p) {
                if (p is num) return p.toDouble();
                if (p is Map && p['p'] is num) {
                  return (p['p'] as num).toDouble();
                }
                if (p is Map && p['precio'] is num) {
                  return (p['precio'] as num).toDouble();
                }
                return 0.0;
              })
              .where((v) => v > 0)
              .toList();
          historialReal[e.key] = valores;
          historialReal['real-${e.key}'] = valores;
          historialReal['real-po-${e.key}'] = valores;
        }
      }
    } catch (_) {}
  }

  /// Baja las ofertas y el historial publicados y reemplaza el respaldo del
  /// asset. Si algo falla (sin red, JSON inválido, lista vacía) se queda con
  /// lo que ya había.
  Future<void> _refrescarEnVivo() async {
    try {
      final texto = await _descargar(Uri.parse(urlOfertas));
      if (texto == null || _disposed) return;
      final datos = jsonDecode(texto);
      final lista = datos is Map<String, Object?> ? datos['ofertas'] : null;
      if (lista is! List<Object?>) return;
      final reales = <Producto>[];
      for (var i = 0; i < lista.length; i++) {
        final item = lista[i];
        if (item is! Map<String, Object?>) continue;
        try {
          final producto = _ofertaRealAProducto(item, i);
          if (producto.ofertas.first.precio > 0 && producto.nombre.isNotEmpty) {
            reales.add(producto);
          }
        } catch (_) {
          // Una oferta mal formada no tira a las demás.
        }
      }
      if (reales.isEmpty || _disposed) return;
      catalogo = reales;
      fuente = 'ofertas reales';
      final textoHistorial = await _descargar(Uri.parse(urlHistorial));
      if (textoHistorial != null) {
        try {
          _aplicarHistorial(jsonDecode(textoHistorial));
        } catch (_) {}
      }
      if (!_disposed) notifyListeners();
    } catch (_) {
      // Sin red o respuesta inválida: se conserva el respaldo.
    }
  }

  void _aplicarHistorial(Object? hist) {
    final series = hist is Map<String, Object?> ? hist['series'] : null;
    if (series is! Map<String, Object?>) return;
    for (final e in series.entries) {
      final puntos = e.value;
      if (puntos is! List<Object?>) continue;
      final valores = puntos
          .map((p) {
            if (p is num) return p.toDouble();
            if (p is Map && p['p'] is num) return (p['p'] as num).toDouble();
            if (p is Map && p['precio'] is num) {
              return (p['precio'] as num).toDouble();
            }
            return 0.0;
          })
          .where((v) => v > 0)
          .toList();
      historialReal[e.key] = valores;
      historialReal['real-${e.key}'] = valores;
      historialReal['real-po-${e.key}'] = valores;
    }
  }

  Producto _ofertaRealAProducto(Map<String, Object?> o, int indice) {
    final tiendaNombre = '${o['tienda'] ?? 'Tienda'}';
    final clave = _claveTiendaReal(tiendaNombre);
    final fecha = DateTime.tryParse('${o['fecha'] ?? ''}');
    final minutos = fecha == null
        ? 0
        : DateTime.now().difference(fecha).inMinutes.clamp(0, 1 << 31);
    final imagen = '${o['imagen'] ?? ''}';
    return Producto(
      id: 'real-${o['id'] ?? indice}',
      nombre: '${o['titulo'] ?? 'Oferta real'}',
      marca: tiendaNombre,
      categoria: '${o['categoria'] ?? 'Otros'}',
      desc: 'Oferta real publicada en $tiendaNombre.',
      img: imagen.isEmpty ? '' : _imagenProxy(imagen),
      enlace: '${o['enlace'] ?? ''}',
      clave: '${o['clave'] ?? ''}',
      ofertas: [
        Oferta(
          t: clave,
          precio: (o['precioCentavos'] as num? ?? 0).toInt(),
          sinEnvio: true,
          hace: minutos,
        ),
      ],
    );
  }

  String _claveTiendaReal(String nombre) {
    const mapa = {
      'amazon': 'amazon',
      'mercado libre': 'mercado',
      'liverpool': 'liverpool',
      'walmart': 'walmart',
      'coppel': 'coppel',
      'sears': 'sears',
      'steam': 'tag',
      'bodega aurrera': 'cart',
    };
    final llave = mapa[nombre.toLowerCase()] ??
        'real-${nombre.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}';
    tiendas.putIfAbsent(llave, () => Tienda(nombre, 'tag'));
    return llave;
  }

  static String _imagenProxy(String url) {
    final grande = url.replaceAll('/150x150/', '/300x300/');
    return 'https://images.weserv.nl/?url=${Uri.encodeComponent(grande)}&w=360&output=jpg&q=82';
  }

  /// Nombre ajustado al rango 2..120 de firestore.rules (C-18).
  String nombreProductoRegla(Producto p) {
    final limpio = Validadores.recortar(
        Validadores.limpiar(p.nombre), LimitesApp.productoMax);
    return limpio.length >= LimitesApp.productoMin ? limpio : 'Oferta';
  }

  /// Tienda ajustada al rango 2..80 de firestore.rules (C-18).
  String nombreTiendaDe(Producto p) {
    final crudo = tiendas[p.mejor.t]?.nombre ?? p.mejor.t;
    final limpio =
        Validadores.recortar(Validadores.limpiar(crudo), LimitesApp.tiendaMax);
    return limpio.length >= LimitesApp.tiendaMin ? limpio : 'Tienda';
  }

  // ---- búsqueda y guardados en Cloud Firestore ----

  List<Producto> get listaBase {
    final q = Formato.normalizar(consulta);
    final lista = q.isEmpty
        ? [...catalogo]
        : catalogo.where((p) {
            final texto =
                Formato.normalizar('${p.nombre} ${p.marca} ${p.categoria}');
            return texto.contains(q);
          }).toList();
    lista.sort((a, b) => a.precioMin.compareTo(b.precioMin));
    return lista;
  }

  Producto? porId(String id) {
    for (final p in catalogo) {
      if (p.id == id) return p;
    }
    for (final p in _catalogoLocal) {
      if (p.id == id) return p;
    }
    return null;
  }

  FavoritoGuardado? favoritoDeProducto(Producto p) {
    final claves = {
      FavoritoGuardado.clave(
        producto: nombreProductoRegla(p),
        tienda: nombreTiendaDe(p),
      ),
      FavoritoGuardado.clave(
        producto: p.nombre,
        tienda: tiendas[p.mejor.t]?.nombre ?? p.mejor.t,
      ),
    };
    for (final fav in _favoritos) {
      if (claves.contains(fav.claveOferta)) return fav;
    }
    return null;
  }

  bool esFavorito(Producto p) => favoritoDeProducto(p) != null;

  Producto? productoDeFavorito(FavoritoGuardado fav) {
    for (final p in catalogo) {
      final clave = FavoritoGuardado.clave(
        producto: nombreProductoRegla(p),
        tienda: nombreTiendaDe(p),
      );
      if (clave == fav.claveOferta) return p;
    }
    final objetivo = Formato.normalizar(fav.producto);
    for (final p in catalogo) {
      if (Formato.normalizar(nombreProductoRegla(p)) == objetivo ||
          Formato.normalizar(p.nombre) == objetivo) {
        return p;
      }
    }
    return null;
  }

  List<ItemGuardado> get itemsGuardados => [
        for (final fav in _favoritos)
          ItemGuardado(favorito: fav, producto: productoDeFavorito(fav)),
      ];

  Future<({bool? guardado, String? error})> alternarFavorito(Producto p) async {
    final usuario = _sesion;
    if (usuario == null) {
      return (guardado: null, error: 'Inicia sesión para guardar favoritos.');
    }
    final previo = favoritoDeProducto(p);
    try {
      if (previo != null) {
        await repositorioFavoritos.eliminar(previo.id);
        _favoritos = await repositorioFavoritos.listar(usuario.id);
        _notificar();
        return (guardado: false, error: null);
      }
      await repositorioFavoritos.guardar(
        FavoritoGuardado(
          id: _uuid.v4(),
          uid: usuario.id,
          producto: nombreProductoRegla(p),
          tienda: nombreTiendaDe(p),
          precioCentavos: p.precioMin,
          moneda: 'MXN',
          creado: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      _favoritos = await repositorioFavoritos.listar(usuario.id);
      _notificar();
      return (guardado: true, error: null);
    } catch (error) {
      return (
        guardado: null,
        error: _mensajeNube(error, 'actualizar tus guardados'),
      );
    }
  }

  Future<String?> quitarFavoritoPorId(String favoritoId) async {
    final usuario = _sesion;
    if (usuario == null) return 'Inicia sesión para modificar tus guardados.';
    try {
      await repositorioFavoritos.eliminar(favoritoId);
      _favoritos = await repositorioFavoritos.listar(usuario.id);
      _notificar();
      return null;
    } catch (error) {
      return _mensajeNube(error, 'quitar el guardado');
    }
  }

  // ---- alertas en Cloud Firestore (ranuras {uid}_0..49, C-21 y D-15) ----

  /// Busca la oferta más barata de hoy que coincida con el término de la alerta
  /// (misma regla de palabras que avisosServicio.js en la API, D-15).
  Producto? productoParaAlerta(AlertaGuardada alerta) {
    final terminoNorm = Formato.normalizar(alerta.termino);
    for (final p in catalogo) {
      if (Formato.normalizar(nombreProductoRegla(p)) == terminoNorm ||
          Formato.normalizar(p.nombre) == terminoNorm) {
        return p;
      }
    }
    final palabras = terminoNorm
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.length >= 2)
        .toList();
    if (palabras.isEmpty) return null;
    Producto? mejorCoincidencia;
    for (final p in catalogo) {
      final palabrasTitulo = Formato.normalizar(p.nombre)
          .split(RegExp(r'[^a-z0-9]+'))
          .where((w) => w.isNotEmpty)
          .toSet();
      final coincide = palabras.every(
        (w) =>
            palabrasTitulo.contains(w) ||
            palabrasTitulo.contains('${w}s') ||
            palabrasTitulo.contains('${w}es'),
      );
      if (!coincide) continue;
      if (mejorCoincidencia == null ||
          p.precioMin < mejorCoincidencia.precioMin) {
        mejorCoincidencia = p;
      }
    }
    return mejorCoincidencia;
  }

  Future<String?> crearAlertaProducto(Producto p, int objetivoCentavos) =>
      crearAlertaTermino(nombreProductoRegla(p), objetivoCentavos);

  Future<String?> crearAlertaTermino(
    String termino,
    int objetivoCentavos,
  ) async {
    final usuario = _sesion;
    if (usuario == null) return 'Inicia sesión para crear alertas.';
    final limpio = Validadores.recortar(
        Validadores.limpiar(termino), LimitesApp.productoMax);
    final invalido = Validadores.producto(limpio) ??
        Validadores.precioCentavos(objetivoCentavos);
    if (invalido != null) return invalido;
    if (!usuario.correoVerificado) return mensajeVerificarAlertas;
    try {
      final ocupadas = (await repositorioAlertas.listar(usuario.id))
          .map((a) => a.id)
          .toSet();
      String? libre;
      for (var n = 0; n < maxAlertas; n++) {
        final candidato = '${usuario.id}_$n';
        if (!ocupadas.contains(candidato)) {
          libre = candidato;
          break;
        }
      }
      if (libre == null) {
        return 'Llegaste al máximo de $maxAlertas alertas. Borra alguna para crear otra.';
      }
      await repositorioAlertas.crear(
        AlertaGuardada(
          id: libre,
          uid: usuario.id,
          termino: limpio,
          objetivoCentavos: objetivoCentavos,
          activa: true,
          creado: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      _alertas = await repositorioAlertas.listar(usuario.id);
      _notificar();
      return null;
    } catch (error) {
      return _mensajeNube(error, 'guardar la alerta');
    }
  }

  Future<String?> alternarAlerta(AlertaGuardada alerta) async {
    final usuario = _sesion;
    if (usuario == null) return 'Inicia sesión para editar alertas.';
    if (!usuario.correoVerificado) return mensajeVerificarAlertas;
    try {
      await repositorioAlertas.actualizar(
        alerta.copiarCon(activa: !alerta.activa),
      );
      _alertas = await repositorioAlertas.listar(usuario.id);
      _notificar();
      return null;
    } catch (error) {
      return _mensajeNube(error, 'actualizar la alerta');
    }
  }

  Future<String?> borrarAlerta(String id) async {
    final usuario = _sesion;
    if (usuario == null) return 'Inicia sesión para borrar alertas.';
    try {
      await repositorioAlertas.borrar(id);
      _alertas = await repositorioAlertas.listar(usuario.id);
      _notificar();
      return null;
    } catch (error) {
      return _mensajeNube(error, 'borrar la alerta');
    }
  }

  // ---- autenticación (SDK nativo + flutter_secure_storage) ----

  Future<UsuarioSesion?> iniciarSesion(String correo, String contrasena) async {
    final usuario = await authRepository.iniciarSesion(
      correo: correo.trim(),
      contrasena: contrasena,
    );
    if (usuario != null) await _aplicarUsuario(usuario);
    return usuario;
  }

  Future<UsuarioSesion?> registrar(
    String nombre,
    String correo,
    String contrasena,
  ) async {
    final usuario = await authRepository.registrar(
      correo: correo.trim(),
      contrasena: contrasena,
      nombre: nombre.trim(),
    );
    if (usuario != null) await _aplicarUsuario(usuario);
    return usuario;
  }

  Future<void> recuperarContrasena(String correo) =>
      authRepository.recuperarContrasena(correo: correo.trim());

  Future<void> reenviarVerificacion() => authRepository.reenviarVerificacion();

  Future<bool> comprobarVerificacion() async {
    final verificado = await authRepository.comprobarVerificacion();
    if (verificado && _sesion != null) {
      _sesion = _sesion!.conCorreoVerificado(true);
      _notificar();
    }
    return verificado;
  }

  Future<void> cerrarSesion() async {
    await avisos?.cerrarSesion();
    await authRepository.cerrarSesion();
    await _aplicarUsuario(null);
  }

  void buscar(String texto) {
    consulta = texto;
    _notificar();
  }

  String _mensajeNube(Object error, String accion) {
    final falla = nubeFailureDeError(error);
    return switch (falla) {
      PermisoNube() => 'No tienes permiso para $accion.',
      ConexionNube() => 'Sin conexión: no se pudo $accion. Revisa tu red.',
      NubeDesconocida() => 'No se pudo $accion. Inténtalo de nuevo.',
    };
  }
}
