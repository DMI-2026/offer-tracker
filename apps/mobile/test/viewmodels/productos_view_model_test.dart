import 'package:cazaofertas/models/http_failure.dart';
import 'package:cazaofertas/models/producto.dart';
import 'package:cazaofertas/repositories/producto_repository.dart';
import 'package:cazaofertas/viewmodels/productos_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeProductoRepository implements ProductoRepository {
  HttpFailure? falloSimulado;
  final List<Producto> productos = [];

  @override
  Future<List<Producto>> listar() async {
    if (falloSimulado != null) throw falloSimulado!;
    return productos;
  }

  @override
  Future<Producto> crear({
    required String nombre,
    required int precioCentavos,
    bool disponible = true,
    String descripcion = '',
    TipoProducto tipo = TipoProducto.electronica,
  }) async {
    if (falloSimulado != null) throw falloSimulado!;
    final nuevo = Producto(
      id: 'p1',
      nombre: nombre,
      precioCentavos: precioCentavos,
      disponible: disponible,
      descripcion: descripcion,
      tipo: tipo,
    );
    productos.add(nuevo);
    return nuevo;
  }

  @override
  Future<Producto> actualizar(
    String id, {
    String? nombre,
    int? precioCentavos,
    bool? disponible,
    String? descripcion,
    TipoProducto? tipo,
  }) async {
    if (falloSimulado != null) throw falloSimulado!;
    final index = productos.indexWhere((p) => p.id == id);
    if (index == -1) throw const ClientFailure(404);
    final p = productos[index];
    final actualizado = Producto(
      id: p.id,
      nombre: nombre ?? p.nombre,
      precioCentavos: precioCentavos ?? p.precioCentavos,
      disponible: disponible ?? p.disponible,
      descripcion: descripcion ?? p.descripcion,
      tipo: tipo ?? p.tipo,
    );
    productos[index] = actualizado;
    return actualizado;
  }

  @override
  Future<Producto> darDeBaja(String id) async {
    return actualizar(id, disponible: false);
  }
}

void main() {
  late FakeProductoRepository repo;
  late ProductosViewModel vm;

  setUp(() {
    repo = FakeProductoRepository();
    vm = ProductosViewModel(repository: repo);
  });

  group('ProductosViewModel - Manejo de permisos y errores', () {
    test('sin permiso (403) lo dice claramente en lugar de culpar a los campos',
        () async {
      repo.falloSimulado = const ClientFailure(403);

      final ok = await vm.crear(
        nombre: 'Teclado Gamer',
        precioCentavos: 150000,
      );

      expect(ok, isFalse);
      expect(
        vm.error,
        'No tienes permiso para guardar el producto. '
        'Solo el personal de Cazaofertas puede modificar el catálogo.',
      );
    });

    test('error de conexión muestra mensaje de red', () async {
      repo.falloSimulado = const ConnectionFailure();

      final ok = await vm.crear(
        nombre: 'Mouse Inalámbrico',
        precioCentavos: 50000,
      );

      expect(ok, isFalse);
      expect(
        vm.error,
        'No pudimos guardar el producto: revisa tu conexión e intenta de nuevo.',
      );
    });

    test('creación exitosa agrega el producto a la lista', () async {
      final ok = await vm.crear(
        nombre: 'Monitor 24 pulgadas',
        precioCentavos: 250000,
      );

      expect(ok, isTrue);
      expect(vm.error, isEmpty);
      expect(vm.productos.length, 1);
      expect(vm.productos.first.nombre, 'Monitor 24 pulgadas');
    });
  });
}
