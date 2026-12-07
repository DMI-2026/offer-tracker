import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/validacion.dart';
import '../nube/repositorio_ofertas_nube.dart';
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
    final error = Validadores.producto(producto) ??
        Validadores.tienda(tienda) ??
        (Validadores.precioDesdeTexto(precio) == null
            ? Validadores.mensajePrecioTexto
            : null);
    return error ?? '';
  }

  /// [productoAnterior]: clave con la que se guardaba antes el mismo
  /// favorito (el término buscado, #108). Se sigue reconociendo para no
  /// duplicar ni «perder» favoritos ya guardados.
  FavoritoGuardado? buscarCoincidencia({
    required String producto,
    required String tienda,
    String? productoAnterior,
  }) {
    final claves = {
      FavoritoGuardado.clave(producto: producto, tienda: tienda),
      if (productoAnterior != null && productoAnterior.trim().isNotEmpty)
        FavoritoGuardado.clave(producto: productoAnterior, tienda: tienda),
    };
    for (final favorito in _favoritos) {
      if (claves.contains(favorito.claveOferta)) return favorito;
    }
    return null;
  }

  bool esFavorito({
    required String producto,
    required String tienda,
    String? productoAnterior,
  }) =>
      buscarCoincidencia(
        producto: producto,
        tienda: tienda,
        productoAnterior: productoAnterior,
      ) !=
      null;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _favoritos = await repositorio.listar(uid);
    } catch (error) {
      _error = _mensaje(error, 'cargar');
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
    final invalido = Validadores.producto(producto) ??
        Validadores.tienda(tienda) ??
        Validadores.precioCentavos(precioCentavos);
    if (invalido != null) {
      _error = invalido;
      _notificar();
      return false;
    }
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
    } catch (error) {
      _error = _mensaje(error, 'guardar');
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
    String? productoAnterior,
  }) async {
    final previo = buscarCoincidencia(
      producto: producto,
      tienda: tienda,
      productoAnterior: productoAnterior,
    );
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
    } catch (error) {
      _error = _mensaje(error, 'quitar');
      _notificar();
      return false;
    }
  }

  String _mensaje(Object error, String accion) {
    final falla = nubeFailureDeError(error);
    return switch (falla) {
      PermisoNube() => 'No tienes permiso para $accion este favorito.',
      ConexionNube() => 'Sin conexión: no se pudo $accion. Revisa tu red.',
      NubeDesconocida() => accion == 'cargar'
          ? 'No pudimos cargar tus favoritos. Revisa tu conexión.'
          : 'No se pudo $accion el favorito. Inténtalo de nuevo.',
    };
  }
}
