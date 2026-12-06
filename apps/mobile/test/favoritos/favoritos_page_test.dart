import 'dart:async';

import 'package:cazaofertas/diseno/tema_app.dart';
import 'package:cazaofertas/favoritos/favorito_guardado.dart';
import 'package:cazaofertas/favoritos/favoritos_controller.dart';
import 'package:cazaofertas/favoritos/favoritos_page.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/inicio/inicio_page.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepositorioControlado implements RepositorioFavoritos {
  Completer<List<FavoritoGuardado>>? pendiente;
  bool fallar = false;
  final List<FavoritoGuardado> datos = [];

  @override
  Future<List<FavoritoGuardado>> listar(String uid) {
    if (pendiente != null) return pendiente!.future;
    if (fallar) return Future.error(Exception('Fallo de red'));
    return Future.value(datos.where((d) => d.uid == uid).toList());
  }

  @override
  Future<void> guardar(FavoritoGuardado favorito) async {
    datos.removeWhere((d) => d.id == favorito.id);
    datos.add(favorito);
  }

  @override
  Future<void> eliminar(String id) async {
    datos.removeWhere((d) => d.id == id);
  }
}

void main() {
  testWidgets(
    'FavoritosPage cubre estados de carga, error con reintento y vacío',
    (tester) async {
      final repo = _RepositorioControlado()
        ..pendiente = Completer<List<FavoritoGuardado>>();
      final controller = FavoritosController(repositorio: repo, uid: 'uid-1');
      addTearDown(controller.dispose);
      var abrioBuscar = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: crearTemaApp(brightness: Brightness.dark),
          home: FavoritosPage(
            uid: 'uid-1',
            controller: controller,
            irABuscar: () => abrioBuscar = true,
          ),
        ),
      );

      // Estado 1: Cargando
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Cargando tus favoritos…'), findsOneWidget);

      // Estado 2: Error y botón Reintentar
      repo.pendiente!.completeError(Exception('Sin red'));
      repo.pendiente = null;
      repo.fallar = true;
      await tester.pumpAndSettle();

      expect(find.text('No pudimos cargar tus favoritos'), findsOneWidget);
      expect(find.byKey(const Key('favoritos-reintentar')), findsOneWidget);

      // Estado 3: Reintenta y pasa a Vacío
      repo.fallar = false;
      await tester.tap(find.byKey(const Key('favoritos-reintentar')));
      await tester.pumpAndSettle();

      expect(find.text('Aún no tienes favoritos guardados.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('favoritos-explorar')));
      expect(abrioBuscar, isTrue);
    },
  );

  testWidgets(
    'FavoritosPage muestra datos y pide confirmación antes de quitar',
    (tester) async {
      final repo = RepositorioFavoritosMemoria(
        iniciales: const [
          FavoritoGuardado(
            id: 'fav-1',
            uid: 'uid-1',
            producto: 'Audífonos Bluetooth',
            tienda: 'Mercado Libre',
            precioCentavos: 45000,
            moneda: 'MXN',
            creado: '2026-11-28T10:00:00.000Z',
          ),
        ],
      );
      final controller = FavoritosController(repositorio: repo, uid: 'uid-1');
      addTearDown(controller.dispose);
      String? terminoBuscado;

      await tester.pumpWidget(
        MaterialApp(
          theme: crearTemaApp(brightness: Brightness.dark),
          home: FavoritosPage(
            uid: 'uid-1',
            controller: controller,
            irABuscar: () {},
            irABuscarTermino: (t) => terminoBuscado = t,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Audífonos Bluetooth'), findsOneWidget);
      expect(find.text('\$450 MXN'), findsOneWidget);

      // Tocar la tarjeta navega a Buscar con el término del producto
      await tester.tap(find.text('Audífonos Bluetooth'));
      expect(terminoBuscado, 'Audífonos Bluetooth');

      // Tocar quitar abre confirmación; cancelar conserva el favorito
      await tester.tap(find.byKey(const Key('favorito-quitar-fav-1')));
      await tester.pumpAndSettle();
      expect(find.text('¿Quitar de favoritos?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Audífonos Bluetooth'), findsOneWidget);

      // Confirmar elimina el favorito de la lista
      await tester.tap(find.byKey(const Key('favorito-quitar-fav-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('favorito-confirmar-quitar')));
      await tester.pumpAndSettle();

      expect(find.text('Audífonos Bluetooth'), findsNothing);
      expect(find.text('Aún no tienes favoritos guardados.'), findsOneWidget);
    },
  );

  testWidgets('InicioPage dispara búsqueda por categoría y acceso a alertas', (
    tester,
  ) async {
    String? termino;
    var abrioAlertas = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: crearTemaApp(brightness: Brightness.dark),
        home: InicioPage(
          irABuscar: () {},
          irABuscarTermino: (t) => termino = t,
          irAAlertas: () => abrioAlertas = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('categoria-audio')));
    expect(termino, 'audífonos');

    await tester.tap(find.byKey(const Key('inicio-alertas')));
    expect(abrioAlertas, isTrue);
  });

  testWidgets('guardar un favorito con precio en pesos y centavos', (
    tester,
  ) async {
    final repo = _RepositorioControlado();
    final controller = FavoritosController(repositorio: repo, uid: 'uid-1');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: FavoritosPage(
          uid: 'uid-1',
          controller: controller,
          irABuscar: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('favorito-nuevo')));
    await tester.pumpAndSettle();
    expect(find.text('Precio en pesos'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('favorito-producto')), 'Licuadora');
    await tester.enterText(find.byKey(const Key('favorito-tienda')), 'Walmart');
    await tester.enterText(find.byKey(const Key('favorito-precio')), '1299.50');
    await tester.tap(find.byKey(const Key('favorito-guardar')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(repo.datos.single.precioCentavos, 129950);
  });
}
