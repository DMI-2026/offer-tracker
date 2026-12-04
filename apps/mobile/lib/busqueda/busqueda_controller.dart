import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/validacion.dart';
import 'repositorio_productos.dart';
import 'repositorio_productos_con_cache.dart';
import 'servicio_conectividad.dart';

enum OrdenOfertas { menorPrecio, mayorPrecio, tiendaAZ }

/// Estado y reglas de la búsqueda: debounce, caché offline, orden y consulta.
///
/// La página solo dibuja y traduce gestos; toda la decisión de qué buscar y
/// qué mostrar offline vive aquí.
class BusquedaController extends ChangeNotifier {
  BusquedaController({
    required RepositorioProductos repositorio,
    ServicioConectividad? conectividad,
    String? consultaInicial,
  })  : _repositorio = repositorio,
        _conectividad = conectividad {
    final inicial = _limpiar(consultaInicial ?? '');
    if (inicial.isNotEmpty) _consulta = inicial;
  }

  static const Duration esperaEscritura = Duration(milliseconds: 350);

  final RepositorioProductos _repositorio;
  final ServicioConectividad? _conectividad;

  Timer? _espera;
  String _consulta = '';
  Future<List<Oferta>>? _resultados;
  bool _modoOffline = false;
  OrdenOfertas _orden = OrdenOfertas.menorPrecio;
  bool _disposed = false;

  String get consulta => _consulta;
  Future<List<Oferta>>? get resultados => _resultados;
  bool get modoOffline => _modoOffline;
  OrdenOfertas get orden => _orden;

  RepositorioProductosConCache? get _cache =>
      _repositorio is RepositorioProductosConCache ? _repositorio : null;

  /// Devuelve el texto ya recortado para que la vista sincronice el campo.
  String editar(String valor) {
    final consulta = _limpiar(valor);
    if (consulta == _consulta) return consulta;
    _espera?.cancel();
    _consulta = consulta;
    _resultados = null;
    _notificar();
    if (consulta.isNotEmpty) {
      _espera = Timer(esperaEscritura, buscar);
    }
    return consulta;
  }

  void aplicarSugerencia(String sugerencia) {
    _espera?.cancel();
    _consulta = _limpiar(sugerencia);
    _resultados = null;
    _notificar();
    unawaited(buscar());
  }

  void actualizarConsultaExterna(String consulta) {
    _espera?.cancel();
    _consulta = _limpiar(consulta);
    _resultados = null;
    _notificar();
  }

  void limpiar() {
    _espera?.cancel();
    _consulta = '';
    _resultados = null;
    _modoOffline = false;
    _notificar();
  }

  void cambiarOrden(OrdenOfertas orden) {
    if (_orden == orden) return;
    _orden = orden;
    _notificar();
  }

  Future<void> buscar() async {
    _espera?.cancel();
    if (_consulta.isEmpty) return;
    _modoOffline = false;
    _notificar();

    if (_conectividad != null && !await _conectividad.hayConexion()) {
      if (_disposed) return;
      final guardadas = cacheDe(_consulta);
      if (guardadas != null) {
        _modoOffline = true;
        _resultados = Future<List<Oferta>>.value(guardadas);
        _notificar();
        return;
      }
    }

    if (_disposed) return;
    _resultados = _repositorio.buscar(_consulta);
    _notificar();
  }

  /// Último resultado guardado para una consulta, si existe.
  List<Oferta>? cacheDe(String consulta) => _cache?.obtenerCache(consulta);

  List<Oferta> ordenar(List<Oferta> originales) {
    final copia = List<Oferta>.of(originales);
    switch (_orden) {
      case OrdenOfertas.menorPrecio:
        copia.sort((a, b) => a.precioCentavos.compareTo(b.precioCentavos));
      case OrdenOfertas.mayorPrecio:
        copia.sort((a, b) => b.precioCentavos.compareTo(a.precioCentavos));
      case OrdenOfertas.tiendaAZ:
        copia.sort((a, b) => a.tienda.compareTo(b.tienda));
    }
    return copia;
  }

  static String _limpiar(String valor) =>
      Validadores.recortar(valor, LimitesApp.busquedaMax);

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _espera?.cancel();
    super.dispose();
  }
}
