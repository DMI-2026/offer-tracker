import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cazaofertas/main.dart';

void main() {
  testWidgets('la pantalla inicial pide un producto', (WidgetTester tester) async {
    await tester.pumpWidget(const CazaofertasApp());

    expect(find.text('Cazaofertas'), findsOneWidget);
    expect(find.text('Escribe un producto para ver dónde está más barato.'),
        findsOneWidget);
  });

  testWidgets('al escribir muestra la consulta', (WidgetTester tester) async {
    await tester.pumpWidget(const CazaofertasApp());

    await tester.enterText(find.byType(TextField), 'audifonos');
    await tester.pump();

    expect(find.text('Ofertas para "audifonos"'), findsOneWidget);
  });
}
