import 'package:cazaofertas/favoritos/favorito_guardado.dart';
import 'package:cazaofertas/favoritos/favoritos_controller.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepositorioFallido implements RepositorioFavoritos {
  bool fallar = true;
  final RepositorioFavoritosMemoria respaldo = RepositorioFavoritosMemoria();

  @override
  Future<List<FavoritoGuardado>> listar(String uid) async {
    if (fallar) throw Exception('Sin red');
    return respaldo.listar(uid);
  }

  @override
  Future<void> guardar(FavoritoGuardado favorito) async {
    if (fallar) throw Exception('Sin red');
    return respaldo.guardar(favorito);
  }

  @override
  Future<void> eliminar(String id) async {
    if (fallar) throw Exception('Sin red');
    return respaldo.eliminar(id);
  }
}

void main() {
  test('valida producto, tienda y precio positivo', () {
    expect(
      FavoritosController.validar(
        producto: 'A',
        tienda: 'Amazon',
        precio: '100',
      ),
      isNotEmpty,
    );
    expect(
      FavoritosController.validar(
        producto: 'Audífonos',
        tienda: 'A',
        precio: '100',
      ),
      isNotEmpty,
    );
    expect(
      FavoritosController.validar(
        producto: 'Audífonos',
        tienda: 'Amazon',
        precio: '0',
      ),
      isNotEmpty,
    );
    expect(
      FavoritosController.validar(
        producto: 'Audífonos',
        tienda: 'Amazon',
        precio: '45000',
      ),
      isEmpty,
    );
  });

  test('guarda, alterna, aísla por uid y elimina favoritos', () async {
    final repo = RepositorioFavoritosMemoria(
      iniciales: const [
        FavoritoGuardado(
          id: 'ajeno-1',
          uid: 'otro-uid',
          producto: 'Teclado',
          tienda: 'Liverpool',
          precioCentavos: 99900,
          moneda: 'MXN',
          creado: '2026-11-28T09:00:00.000Z',
        ),
      ],
    );
    final controller = FavoritosController(repositorio: repo, uid: 'uid-1');
    addTearDown(controller.dispose);

    await controller.cargar();
    expect(controller.favoritos, isEmpty);

    final agregado = await controller.alternar(
      producto: 'Audífonos Bluetooth',
      tienda: 'Mercado Libre',
      precioCentavos: 45000,
    );
    expect(agregado, isTrue);
    expect(controller.favoritos, hasLength(1));
    expect(
      controller.esFavorito(
        producto: 'audífonos bluetooth',
        tienda: 'mercado libre',
      ),
      isTrue,
    );

    final quitado = await controller.alternar(
      producto: 'Audífonos Bluetooth',
      tienda: 'Mercado Libre',
      precioCentavos: 45000,
    );
    expect(quitado, isFalse);
    expect(controller.favoritos, isEmpty);
  });

  test('informa error legible y se recupera al reintentar', () async {
    final repo = _RepositorioFallido();
    final controller = FavoritosController(repositorio: repo, uid: 'uid-1');
    addTearDown(controller.dispose);

    await controller.cargar();
    expect(controller.error, contains('No pudimos cargar tus favoritos'));
    expect(controller.favoritos, isEmpty);

    repo.fallar = false;
    await repo.guardar(
      const FavoritoGuardado(
        id: 'fav-1',
        uid: 'uid-1',
        producto: 'Monitor 24"',
        tienda: 'Amazon',
        precioCentavos: 249900,
        moneda: 'MXN',
        creado: '2026-11-28T10:00:00.000Z',
      ),
    );
    await controller.cargar();

    expect(controller.error, isNull);
    expect(controller.favoritos, hasLength(1));
  });
}
