import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'favorito_guardado.dart';
import 'repositorio_favoritos.dart';

class FavoritosController extends ChangeNotifier {
  FavoritosController({required this.repositorio, required this.uid});

  final RepositorioFavoritos repositorio;
  final String uid;
  final Uuid _uuid = const Uuid();

  List<FavoritoGuardado> _favoritos = const [];
  bool _cargando = false;
  String? _error;
  bool _disposed = false;

  List<FavoritoGuardado> get favoritos => _favoritos;
  bool get cargando => _cargando;
  String? get error => _error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notificar() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  static String validar({
    required String producto,
    required String tienda,
    required String precio,
  }) {
    if (producto.trim().length < 2) {
      return 'Escribe el nombre del producto (mínimo 2 letras).';
    }
    if (tienda.trim().length < 2) {
      return 'Escribe el nombre de la tienda (mínimo 2 letras).';
    }
    final centavos = int.tryParse(precio.trim());
    if (centavos == null || centavos <= 0) {
      return 'Escribe un precio entero y positivo en centavos.';
    }
    return '';
  }

  FavoritoGuardado? buscarCoincidencia({
    required String producto,
    required String tienda,
  }) {
    final buscada = FavoritoGuardado.clave(producto: producto, tienda: tienda);
    for (final favorito in _favoritos) {
      if (favorito.claveOferta == buscada) return favorito;
    }
    return null;
  }

  bool esFavorito({required String producto, required String tienda}) =>
      buscarCoincidencia(producto: producto, tienda: tienda) != null;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _favoritos = await repositorio.listar(uid);
    } catch (_) {
      _error = 'No pudimos cargar tus favoritos. Revisa tu conexión.';
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  Future<bool> guardar({
    required String producto,
    required String tienda,
    required int precioCentavos,
    String moneda = 'MXN',
  }) async {
    final previo = buscarCoincidencia(producto: producto, tienda: tienda);
    try {
      await repositorio.guardar(
        FavoritoGuardado(
          id: previo?.id ?? _uuid.v4(),
          uid: uid,
          producto: producto.trim(),
          tienda: tienda.trim(),
          precioCentavos: precioCentavos,
          moneda: moneda.trim().isEmpty ? 'MXN' : moneda.trim().toUpperCase(),
          creado: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      await cargar();
      return true;
    } catch (_) {
      _error = 'No se pudo guardar el favorito.';
      _notificar();
      return false;
    }
  }

  /// Alterna el estado de favorito de una oferta.
  /// Devuelve `true` si se guardó, `false` si se quitó y `null` si falló.
  Future<bool?> alternar({
    required String producto,
    required String tienda,
    required int precioCentavos,
    String moneda = 'MXN',
  }) async {
    final previo = buscarCoincidencia(producto: producto, tienda: tienda);
    if (previo != null) {
      final quitado = await eliminar(previo.id);
      return quitado ? false : null;
    }
    final guardado = await guardar(
      producto: producto,
      tienda: tienda,
      precioCentavos: precioCentavos,
      moneda: moneda,
    );
    return guardado ? true : null;
  }

  Future<bool> eliminar(String id) async {
    try {
      await repositorio.eliminar(id);
      await cargar();
      return true;
    } catch (_) {
      _error = 'No se pudo quitar el favorito.';
      _notificar();
      return false;
    }
  }
}
