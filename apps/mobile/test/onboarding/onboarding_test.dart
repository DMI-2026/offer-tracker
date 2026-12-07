import 'package:cazaofertas/onboarding/onboarding_page.dart';
import 'package:cazaofertas/onboarding/preferencias_onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('el onboarding tiene tres pasos y marca que ya se vio', (
    tester,
  ) async {
    final prefs = PreferenciasOnboardingMemoria();
    var terminado = false;

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingPage(
          preferencias: prefs,
          alTerminar: () => terminado = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding-titulo-0')), findsOneWidget);
    expect(find.byKey(const Key('onboarding-paginas')), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-siguiente')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding-titulo-1')), findsOneWidget);
    // #108: los reportes son privados; no se «publican».
    expect(find.text('Reporta precios reales'), findsNothing);
    expect(find.textContaining('solo tú los ves'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-siguiente')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding-titulo-2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-siguiente')));
    await tester.pumpAndSettle();

    expect(terminado, isTrue);
    expect(await prefs.yaVisto(), isTrue);
  });
}
