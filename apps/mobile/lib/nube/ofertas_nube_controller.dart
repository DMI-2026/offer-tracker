import 'package:flutter/foundation.dart';

import 'oferta_nube.dart';
import 'repositorio_ofertas_nube.dart';

class OfertasNubeController extends ChangeNotifier {
  OfertasNubeController(this._repository);

  final RepositorioOfertasNube _repository;
  List<OfertaNube> _ofertas = const [];
  bool _cargando = false;
  String _error = '';

  List<OfertaNube> get ofertas => _ofertas;
  bool get cargando => _cargando;
  String get error => _error;

  Future<void> cargar() async {
    _cargando = true;
    _error = '';
    notifyListeners();
    try {
      _ofertas = await _repository.listar();
    } on NubeFailure catch (falla) {
      _error = _mensaje(falla, 'leer las ofertas');
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> crear({
    required String producto,
    required String tienda,
    required int precioCentavos,
  }) async {
    _cargando = true;
    _error = '';
    notifyListeners();
    try {
      final nueva = await _repository.crear(
        OfertaNube(
          id: '',
          producto: producto.trim(),
          tienda: tienda.trim(),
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
      notifyListeners();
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
