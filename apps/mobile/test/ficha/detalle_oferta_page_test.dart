import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/ficha/detalle_oferta_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ofertas = [
    Oferta('Amazon', 49900, 'MXN', DateTime(2026, 11, 28), '',
        'Audífonos Sony WH-CH520'),
    Oferta('Mercado Libre', 45000, 'MXN', DateTime(2026, 11, 28), '',
        'Audífonos JBL Tune 520'),
    Oferta('Liverpool', 52000, 'MXN', DateTime(2026, 11, 28), '',
        'Audífonos Sony WH-CH520'),
  ];

  Future<void> abrir(
    WidgetTester tester, {
    List<int>? historial,
    VoidCallback? onReportar,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DetalleOfertaPage(
          oferta: ofertas.first,
          ofertas: ofertas,
          consulta: 'audífonos',
          historial: historial,
          onReportar: onReportar,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('la ficha muestra comparativa y acción de reportar', (
    tester,
  ) async {
    var reportes = 0;
    await abrir(tester, onReportar: () => reportes++);

    expect(find.text('Otras ofertas para «audífonos»'), findsOneWidget);
    expect(find.text('Comparación entre tiendas'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('detalle-reportar')),
      200,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('detalle-reportar')));
    await tester.pumpAndSettle();
    expect(reportes, 1);
  });

  testWidgets(
      'sin quién atienda el reporte no ofrece un botón que no hace '
      'nada', (tester) async {
    await abrir(tester);

    expect(find.byKey(const Key('detalle-reportar')), findsNothing);
  });

  testWidgets(
      '#108 cada fila dice qué producto es y se resalta la más barata, '
      'no la que se tocó', (tester) async {
    await abrir(tester);

    expect(find.text('Audífonos JBL Tune 520'), findsOneWidget);
    expect(find.text('Audífonos Sony WH-CH520'), findsNWidgets(2));
    final resaltada = find.byKey(const Key('detalle-mas-barata'));
    expect(resaltada, findsOneWidget);
    expect(
      find.descendant(of: resaltada, matching: find.text('Mercado Libre')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: resaltada, matching: find.text('Amazon')),
      findsNothing,
    );
  });

  testWidgets('sin historial real oculta la sección (no inventa una gráfica)',
      (tester) async {
    await abrir(tester);

    expect(find.text('Historial de precios'), findsNothing);
    expect(find.byKey(const Key('detalle-grafico')), findsNothing);
    expect(find.textContaining('bajó'), findsNothing);
    expect(find.textContaining('30 días'), findsNothing);
  });

  testWidgets('con historial real dibuja la gráfica y resume mínimo y máximo', (
    tester,
  ) async {
    await abrir(tester, historial: [52000, 47000, 49900]);

    expect(find.text('Historial de precios'), findsOneWidget);
    // Cada fila ahora dice su producto: la gráfica queda más abajo.
    await tester.scrollUntilVisible(
      find.byKey(const Key('detalle-grafico')),
      200,
    );
    expect(find.byKey(const Key('detalle-grafico')), findsOneWidget);
    expect(
      find.text('Mínimo 470.00 MXN y máximo 520.00 MXN en 3 registros.'),
      findsOneWidget,
    );
  });

  testWidgets('ya no ofrece ordenar por cercanía (coordenadas inventadas)',
      (tester) async {
    await abrir(tester, onReportar: () {});

    expect(find.text('Ordenar por cercanía'), findsNothing);
    expect(find.byKey(const Key('detalle-cercania')), findsNothing);
  });
}
