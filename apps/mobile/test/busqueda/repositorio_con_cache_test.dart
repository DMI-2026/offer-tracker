import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/repositorio_productos_con_cache.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepositorioControlado implements RepositorioProductos {
  bool fallar = false;
  List<Oferta> ofertas = [
    Oferta(
      'Tienda',
      49900,
      'MXN',
      DateTime(2026, 11, 28),
    ),
  ];

  @override
  Future<List<Oferta>> buscar(String consulta) async {
    if (fallar) throw StateError('Sin red');
    return ofertas;
  }
}

void main() {
  test('guarda el último resultado y lo devuelve si la red falla', () async {
    final original = _RepositorioControlado();
    final cache = RepositorioProductosConCache(original);

    final primeras = await cache.buscar('audifonos');
    expect(primeras, hasLength(1));
    expect(cache.tieneCache('AUDÍFONOS'), isFalse);
    expect(cache.tieneCache('audifonos'), isTrue);

    original.fallar = true;
    final guardadas = await cache.buscar('audifonos');
    expect(guardadas, hasLength(1));
    expect(guardadas.single.precioCentavos, 49900);
  });

  test('sin caché propaga el error para mostrar el estado de reintento',
      () async {
    final original = _RepositorioControlado()..fallar = true;
    final cache = RepositorioProductosConCache(original);

    expect(
      () => cache.buscar('audifonos'),
      throwsA(isA<StateError>()),
    );
  });
}
