import 'package:cazaofertas/nivelacion_t3/lista_tres_estados_page.dart';
import 'package:cazaofertas/nivelacion_t3/repositorio_ofertas_falso.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// IA: Prueba de widgets propuesta con ChatGPT y revisada paso a paso.
void main() {
  testWidgets('muestra carga, error y lista después de reintentar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ListaTresEstadosPage(
          repositorio: RepositorioOfertasFalso(espera: Duration.zero),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Algo salió mal'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNWidgets(5));
    expect(find.text('Audífonos Bluetooth'), findsOneWidget);
    expect(find.text('Amazon'), findsOneWidget);
    expect(find.text(r'$449.00 MXN'), findsOneWidget);
  });
}
