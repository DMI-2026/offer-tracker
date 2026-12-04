import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/ficha/detalle_oferta_page.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ofertas = [
    Oferta('Amazon', 49900, 'MXN', DateTime(2026, 11, 28)),
    Oferta('Mercado Libre', 45000, 'MXN', DateTime(2026, 11, 28)),
    Oferta('Liverpool', 52000, 'MXN', DateTime(2026, 11, 28)),
  ];

  testWidgets('la ficha muestra comparativa, histórico y acción de reportar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DetalleOfertaPage(oferta: ofertas.first, ofertas: ofertas),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Comparación entre tiendas'), findsOneWidget);
    expect(find.text('Historial de 30 días'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('detalle-reportar')),
      200,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detalle-reportar')), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  test('el histórico es determinista y termina en el precio actual', () {
    final historial = DetalleOfertaPage.historial(ofertas.first);
    expect(historial, hasLength(30));
    expect(historial.last, ofertas.first.precioCentavos);
    expect(
      historial,
      DetalleOfertaPage.historial(ofertas.first),
      reason: 'misma entrada produce la misma curva',
    );
  });
}
