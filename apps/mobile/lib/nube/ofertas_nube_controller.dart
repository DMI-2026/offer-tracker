import 'package:flutter/foundation.dart';

import '../core/validacion.dart';
import 'oferta_nube.dart';
import 'repositorio_ofertas_nube.dart';

class OfertasNubeController extends ChangeNotifier {
  OfertasNubeController(this._repository);

  final RepositorioOfertasNube _repository;
  List<OfertaNube> _ofertas = const [];
  bool _cargando = false;
  String _error = '';
  bool _disposed = false;
  bool _esEditor = false;

  List<OfertaNube> get ofertas => _ofertas;

  /// Solo los editores (`editores/{uid}` activo) escriben el catálogo; a los
  /// demás la pantalla no les muestra el formulario ni la lista.
  bool get esEditor => _esEditor;
  bool get cargando => _cargando;
  String get error => _error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Comprueba si [uid] es editor y, solo entonces, carga el catálogo.
  Future<void> iniciar(String uid) async {
    _esEditor = await _repository.esEditor(uid);
    if (_disposed) return;
    if (_esEditor) {
      await cargar();
    } else {
      _notificar();
    }
  }

  Future<void> cargar() async {
    _cargando = true;
    _error = '';
    _notificar();
    try {
      _ofertas = await _repository.listar();
    } on NubeFailure catch (falla) {
      _error = _mensaje(falla, 'leer las ofertas');
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  Future<bool> crear({
    required String producto,
    required String tienda,
    required int precioCentavos,
  }) async {
    final invalido = Validadores.producto(producto) ??
        Validadores.tienda(tienda) ??
        Validadores.precioCentavos(precioCentavos);
    if (invalido != null) {
      _error = invalido;
      _notificar();
      return false;
    }
    _cargando = true;
    _error = '';
    _notificar();
    try {
      final nueva = await _repository.crear(
        OfertaNube(
          id: '',
          producto: Validadores.limpiar(producto),
          tienda: Validadores.limpiar(tienda),
          precioCentavos: precioCentavos,
          moneda: 'MXN',
          activa: true,
        ),
      );
      _ofertas = [..._ofertas, nueva]
        ..sort((a, b) => a.producto.compareTo(b.producto));
      return true;
    } on NubeFailure catch (falla) {
      _error = _mensaje(falla, 'guardar la oferta');
      return false;
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  String _mensaje(NubeFailure falla, String accion) => switch (falla) {
        PermisoNube() =>
          'No tienes permiso para $accion. Solo una cuenta editora puede cambiar el catálogo.',
        ConexionNube() =>
          'No pudimos $accion: revisa tu conexión e intenta de nuevo.',
        NubeDesconocida() => 'Ocurrió un error al $accion.',
      };
}
