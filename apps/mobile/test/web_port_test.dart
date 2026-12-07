import 'package:cazaofertas/web/app.dart';
import 'package:cazaofertas/web/ficha.dart';
import 'package:cazaofertas/web/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('el port abre, busca y guarda', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const CazaApp());
    await tester.pumpAndSettle();

    expect(find.text('Cazaofertas'), findsOneWidget);
    expect(find.text('OFERTAS'), findsOneWidget);
    expect(find.byType(SliverGrid), findsAny);
    expect(find.byType(TarjetaProducto), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'audifonos');
    await tester.pumpAndSettle();

    // abre la ficha del primer producto y la cierra
    await tester.ensureVisible(find.byType(TarjetaProducto).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(FichaPantalla), findsOneWidget);
    expect(find.text('Precio objetivo'), findsWidgets);
    await tester.tap(
      find.descendant(
        of: find.byType(FichaPantalla),
        matching: find.byIcon(Icons.close_rounded),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardados').last);
    await tester.pumpAndSettle();
    expect(find.text('FAVORITOS'), findsOneWidget);

    await tester.tap(find.text('Cuenta').last);
    await tester.pumpAndSettle();
    expect(find.text('CUENTA'), findsOneWidget);
  });
}
