import '../models/producto.dart';

abstract interface class ProductoRepository {
  Future<List<Producto>> listar();

  Future<Producto> crear({
    required String nombre,
    required int precioCentavos,
    bool disponible = true,
    String descripcion = '',
    TipoProducto tipo = TipoProducto.electronica,
  });

  Future<Producto> actualizar(
    String id, {
    String? nombre,
    int? precioCentavos,
    bool? disponible,
    String? descripcion,
    TipoProducto? tipo,
  });

  Future<Producto> darDeBaja(String id);
}
