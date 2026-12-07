import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/widgets/lista_ofertas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> mostrar(WidgetTester tester, List<Oferta> ofertas) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListaOfertas(consulta: 'audífonos', ofertas: ofertas),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cada tarjeta dice qué producto es y la etiqueta es «más barata»',
      (tester) async {
    await mostrar(tester, [
      Oferta('Amazon', 45000, 'MXN', DateTime(2026, 11, 28), '',
          'Audífonos Sony WH-CH520'),
      Oferta('Liverpool', 99900, 'MXN', DateTime(2026, 11, 28), '',
          'Audífonos JBL Tune 770'),
    ]);

    expect(find.text('Audífonos Sony WH-CH520'), findsOneWidget);
    expect(find.text('Audífonos JBL Tune 770'), findsOneWidget);
    // Son productos distintos: «mejor» sugería que era el mismo más barato.
    expect(find.text('MEJOR'), findsNothing);
    expect(find.text('MÁS BARATA'), findsOneWidget);
    expect(find.textContaining('datos de ejemplo'), findsNothing);
  });

  testWidgets(
      '#108 cuenta ofertas (no tiendas) y marca «MÁS BARATA» solo en una, '
      'la de menor precio', (tester) async {
    await mostrar(tester, [
      // Ordenadas de mayor a menor, con un empate en el mínimo.
      Oferta('Liverpool', 99900, 'MXN', DateTime(2026, 11, 28)),
      Oferta('Amazon', 45000, 'MXN', DateTime(2026, 11, 28)),
      Oferta('Amazon', 45000, 'MXN', DateTime(2026, 11, 28)),
    ]);

    expect(find.text('3 ofertas'), findsOneWidget);
    expect(find.textContaining('tiendas'), findsNothing);
    expect(find.text('MÁS BARATA'), findsOneWidget);
    final tarjetaConEtiqueta = find.ancestor(
      of: find.text('MÁS BARATA'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: tarjetaConEtiqueta, matching: find.text('Amazon')),
      findsOneWidget,
    );
  });

  testWidgets('con una sola oferta no hay con qué compararla', (tester) async {
    await mostrar(tester, [
      Oferta('Amazon', 45000, 'MXN', DateTime(2026, 11, 28)),
    ]);

    expect(find.text('1 oferta'), findsOneWidget);
    expect(find.text('MÁS BARATA'), findsNothing);
  });

  testWidgets('si la API respondió con el catálogo de ejemplo, lo avisa',
      (tester) async {
    await mostrar(tester, [
      Oferta('Amazon', 45000, 'MXN', DateTime(2026, 11, 28), '', 'Audífonos',
          true),
    ]);

    expect(
      find.text(
        'Son datos de ejemplo: el proveedor de precios no está disponible.',
      ),
      findsOneWidget,
    );
  });
}
