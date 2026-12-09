// Datos y estado del port: mismos JSON que la web (assets/datos) y las mismas
// derivaciones de js/estado.js. La persistencia usa shared_preferences con la
// misma forma que el almacen de la web.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  });

  final String id;
  final String nombre;
  final String marca;
  final String categoria;
  final String desc;
  final String img;
  final List<Oferta> ofertas;
  final String enlace;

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

  /// Serie determinista de 30 días, igual que js/estado.js.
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

class Alerta {
  Alerta({
    required this.id,
    required this.productoId,
    required this.objetivo,
    this.activa = true,
    this.notificada = false,
  });

  final String id;
  final String productoId;
  final int objetivo;
  bool activa;
  bool notificada;

  Map<String, dynamic> aJson() => {
        'id': id,
        'productoId': productoId,
        'objetivo': objetivo,
        'activa': activa,
        'notificada': notificada,
      };

  factory Alerta.desdeJson(Map<String, dynamic> j) => Alerta(
        id: '${j['id']}',
        productoId: '${j['productoId']}',
        objetivo: (j['objetivo'] as num).toInt(),
        activa: j['activa'] != false,
        notificada: j['notificada'] == true,
      );
}

class Sesion {
  const Sesion({
    required this.correo,
    this.nombre = '',
    this.verificado = false,
    this.idToken = '',
    this.refreshToken = '',
  });

  final String correo;
  final String nombre;
  final bool verificado;
  final String idToken;
  final String refreshToken;

  Map<String, dynamic> aJson() => {
        'correo': correo,
        'nombre': nombre,
        'verificado': verificado,
        'idToken': idToken,
        'refreshToken': refreshToken,
      };

  factory Sesion.desdeJson(Map<String, dynamic> j) => Sesion(
        correo: '${j['correo'] ?? ''}',
        nombre: '${j['nombre'] ?? ''}',
        verificado: j['verificado'] == true,
        idToken: '${j['idToken'] ?? ''}',
        refreshToken: '${j['refreshToken'] ?? ''}',
      );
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

/// Catálogo + estado de la app (equivalente a CazaApp.runtime + CazaEstado).
class CazaEstado extends ChangeNotifier {
  CazaEstado._(this._prefs);

  static const _clave = 'cazaofertas.v1';

  final SharedPreferences _prefs;
  final Map<String, Tienda> tiendas = {};
  List<String> categorias = const [];
  List<Producto> _catalogoLocal = const [];
  List<Producto> catalogo = const [];
  String fuente = 'catálogo local';
  Map<String, List<double>> historialReal = {};

  String consulta = '';
  List<String> favoritos = [];
  List<Alerta> alertas = [];
  Sesion? sesion;

  static Future<CazaEstado> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final estado = CazaEstado._(prefs);
    await estado._cargarDatos();
    estado._cargarGuardado();
    return estado;
  }

  Future<void> _cargarDatos() async {
    final catalogoJson =
        jsonDecode(await rootBundle.loadString('assets/datos/catalogo.json'))
            as Map<String, dynamic>;
    final jsonTiendas = catalogoJson['tiendas'] as Map<String, dynamic>;
    for (final e in jsonTiendas.entries) {
      final t = e.value as Map<String, dynamic>;
      tiendas[e.key] = Tienda('${t['nombre']}', '${t['icono']}');
    }
    categorias = (catalogoJson['categorias'] as List).map((e) => '$e').toList();
    _catalogoLocal = (catalogoJson['productos'] as List).map((e) {
      final p = e as Map<String, dynamic>;
      return Producto(
        id: '${p['id']}',
        nombre: '${p['nombre']}',
        marca: '${p['marca']}',
        categoria: '${p['categoria']}',
        desc: '${p['desc']}',
        img: '${p['img']}',
        ofertas: (p['ofertas'] as List).map((o) {
          final of = o as Map<String, dynamic>;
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
          jsonDecode(await rootBundle.loadString('assets/datos/ofertas.json'))
              as Map<String, dynamic>;
      final lista = ofertas['ofertas'] as List;
      reales = [
        for (var i = 0; i < lista.length; i++)
          _ofertaRealAProducto(lista[i] as Map<String, dynamic>, i),
      ];
    } catch (_) {
      reales = [];
    }
    catalogo = reales.isNotEmpty ? reales : _catalogoLocal;
    fuente = reales.isNotEmpty ? 'ofertas reales' : 'catálogo de ejemplo';

    try {
      final hist =
          jsonDecode(await rootBundle.loadString('assets/datos/historial.json'))
              as Map<String, dynamic>;
      final series = hist['series'] as Map<String, dynamic>?;
      if (series != null) {
        for (final e in series.entries) {
          final puntos = (e.value as List);
          historialReal[e.key] = puntos
              .map((p) {
                if (p is num) return p.toDouble();
                if (p is Map && p['precio'] is num) {
                  return (p['precio'] as num).toDouble();
                }
                return 0.0;
              })
              .where((v) => v > 0)
              .toList();
        }
      }
    } catch (_) {}
  }

  Producto _ofertaRealAProducto(Map<String, dynamic> o, int indice) {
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
      ofertas: [
        Oferta(
            t: clave,
            precio: (o['precioCentavos'] as num? ?? 0).toInt(),
            sinEnvio: true,
            hace: minutos),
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

  void _cargarGuardado() {
    final crudo = _prefs.getString(_clave);
    if (crudo == null) return;
    try {
      final j = jsonDecode(crudo) as Map<String, dynamic>;
      favoritos = ((j['favoritos'] as List?) ?? []).map((e) => '$e').toList();
      alertas = ((j['alertas'] as List?) ?? [])
          .map((e) => Alerta.desdeJson(e as Map<String, dynamic>))
          .toList();
      final s = j['sesion'];
      if (s is Map<String, dynamic>) sesion = Sesion.desdeJson(s);
    } catch (_) {}
  }

  void persistir() {
    _prefs.setString(
      _clave,
      jsonEncode({
        'favoritos': favoritos,
        'alertas': alertas.map((a) => a.aJson()).toList(),
        'sesion': sesion?.aJson(),
      }),
    );
  }

  // ---- búsqueda y favoritos (mismas reglas que js/filtros.js) ----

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

  bool esFavorito(String id) => favoritos.contains(id);

  /// Devuelve true si queda guardado.
  bool alternarFavorito(Producto p) {
    if (favoritos.contains(p.id)) {
      favoritos.remove(p.id);
      persistir();
      notifyListeners();
      return false;
    }
    favoritos.insert(0, p.id);
    persistir();
    notifyListeners();
    return true;
  }

  List<Producto> get productosGuardados =>
      favoritos.map(porId).whereType<Producto>().toList();

  void quitarFavorito(String id) {
    favoritos.remove(id);
    persistir();
    notifyListeners();
  }

  // ---- alertas ----

  void crearAlerta(Producto p, int objetivo) {
    alertas.insert(
      0,
      Alerta(
          id: 'a${DateTime.now().millisecondsSinceEpoch}',
          productoId: p.id,
          objetivo: objetivo),
    );
    persistir();
    notifyListeners();
  }

  void alternarAlerta(String id) {
    for (final a in alertas) {
      if (a.id == id) {
        a.activa = !a.activa;
        a.notificada = false;
      }
    }
    persistir();
    notifyListeners();
  }

  void borrarAlerta(String id) {
    alertas.removeWhere((a) => a.id == id);
    persistir();
    notifyListeners();
  }

  // ---- sesión ----

  void guardarSesion(Sesion s) {
    sesion = s;
    persistir();
    notifyListeners();
  }

  void cerrarSesion() {
    sesion = null;
    persistir();
    notifyListeners();
  }

  void buscar(String texto) {
    consulta = texto;
    notifyListeners();
  }
}
