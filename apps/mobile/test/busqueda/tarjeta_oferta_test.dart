import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/widgets/tarjeta_oferta.dart';
import 'package:cazaofertas/favoritos/favorito_guardado.dart';
import 'package:cazaofertas/favoritos/favoritos_controller.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// #108: el favorito guarda el producto de la oferta, no el término buscado.
void main() {
  final sony = Oferta('Amazon', 45000, 'MXN', DateTime(2026, 11, 28), '',
      'Audífonos Sony WH-CH520');

  Future<FavoritosController> montar(
    WidgetTester tester, {
    required Oferta oferta,
    List<FavoritoGuardado> iniciales = const [],
  }) async {
    final repositorio = RepositorioFavoritosMemoria(iniciales: iniciales);
    final favoritos = FavoritosController(repositorio: repositorio, uid: 'u1');
    addTearDown(favoritos.dispose);
    await favoritos.cargar();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TarjetaOferta(
            consulta: 'audífonos',
            oferta: oferta,
            ofertas: [oferta],
            mejor: false,
            favoritos: favoritos,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return favoritos;
  }

  testWidgets('guarda el nombre del producto de la oferta', (tester) async {
    final favoritos = await montar(tester, oferta: sony);

    await tester.tap(find.byKey(const Key('oferta-fav-Amazon')));
    await tester.pumpAndSettle();

    expect(favoritos.favoritos.single.producto, 'Audífonos Sony WH-CH520');
    expect(favoritos.favoritos.single.tienda, 'Amazon');
  });

  testWidgets('si la oferta no trae nombre, guarda el término buscado',
      (tester) async {
    final favoritos = await montar(
      tester,
      oferta: Oferta('Amazon', 45000, 'MXN', DateTime(2026, 11, 28)),
    );

    await tester.tap(find.byKey(const Key('oferta-fav-Amazon')));
    await tester.pumpAndSettle();

    expect(favoritos.favoritos.single.producto, 'audífonos');
  });

  testWidgets(
      'un favorito guardado antes con el término se reconoce y se puede '
      'quitar', (tester) async {
    final favoritos = await montar(
      tester,
      oferta: sony,
      iniciales: const [
        FavoritoGuardado(
          id: 'viejo',
          uid: 'u1',
          producto: 'audífonos',
          tienda: 'Amazon',
          precioCentavos: 45000,
          moneda: 'MXN',
          creado: '2026-11-01T00:00:00.000Z',
        ),
      ],
    );

    expect(find.byTooltip('Quitar de favoritos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('oferta-fav-Amazon')));
    await tester.pumpAndSettle();

    expect(favoritos.favoritos, isEmpty);
    expect(find.text('Quitado de tus favoritos.'), findsOneWidget);
  });
}
