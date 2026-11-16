import 'package:flutter/foundation.dart';

import '../models/http_failure.dart';
import '../models/producto.dart';
import '../repositories/producto_repository.dart';

/// ViewModel para gestionar el catálogo de productos y traducir
/// fallos remotos (incluyendo rechazos de permisos 403) a mensajes claros.
class ProductosViewModel extends ChangeNotifier {
  final ProductoRepository _repository;

  List<Producto> _productos = [];
  bool _cargando = false;
  String _error = '';

  ProductosViewModel({required ProductoRepository repository})
      : _repository = repository;

  List<Producto> get productos => List.unmodifiable(_productos);
  bool get cargando => _cargando;
  String get error => _error;

  String mensajeError(HttpFailure failure, String queHacer) {
    return switch (failure) {
      ConnectionFailure() =>
        'No pudimos $queHacer: revisa tu conexión e intenta de nuevo.',
      // Con Firestore, 403 significa que las reglas denegaron la escritura por falta de rol.
      ClientFailure(statusCode: 403) =>
        'No tienes permiso para $queHacer. Solo el personal de Cazaofertas puede modificar el catálogo.',
      ClientFailure(:final statusCode) =>
        'El servidor rechazó los datos ($statusCode). Revisa los campos e intenta de nuevo.',
      ServerFailure(:final statusCode) =>
        'El servidor tuvo un problema ($statusCode). Intenta de nuevo más tarde.',
      UnknownFailure() =>
        'Ocurrió un error inesperado al $queHacer. Intenta de nuevo.',
    };
  }

  Future<void> cargar() async {
    _cargando = true;
    _error = '';
    notifyListeners();

    try {
      _productos = await _repository.listar();
    } on HttpFailure catch (e) {
      _error = mensajeError(e, 'cargar los productos');
    } catch (_) {
      _error = 'Error inesperado al cargar los productos.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> crear({
    required String nombre,
    required int precioCentavos,
    String descripcion = '',
    TipoProducto tipo = TipoProducto.electronica,
  }) async {
    _cargando = true;
    _error = '';
    notifyListeners();

    try {
      final nuevo = await _repository.crear(
        nombre: nombre,
        precioCentavos: precioCentavos,
        descripcion: descripcion,
        tipo: tipo,
      );
      _productos = [..._productos, nuevo]
        ..sort((a, b) => a.nombre.compareTo(b.nombre));
      return true;
    } on HttpFailure catch (e) {
      _error = mensajeError(e, 'guardar el producto');
      return false;
    } catch (_) {
      _error = 'Error inesperado al guardar el producto.';
      return false;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> darDeBaja(String id) async {
    _cargando = true;
    _error = '';
    notifyListeners();

    try {
      await _repository.darDeBaja(id);
      _productos = _productos.where((p) => p.id != id).toList();
      return true;
    } on HttpFailure catch (e) {
      _error = mensajeError(e, 'dar de baja el producto');
      return false;
    } catch (_) {
      _error = 'Error inesperado al dar de baja el producto.';
      return false;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }
}
