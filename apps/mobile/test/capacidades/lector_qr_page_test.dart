import 'package:cazaofertas/capacidades/lector_qr_page.dart';
import 'package:cazaofertas/capacidades/servicio_qr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// #52: el lector entrega solo el primer código válido de cada captura, ya
/// normalizado, y no entrega nada si ninguno sirve. La cámara no se usa: se
/// invoca el `onDetect` del MobileScanner con capturas armadas a mano.
void main() {
  late List<String> entregados;

  Future<void Function(BarcodeCapture)> montar(WidgetTester tester) async {
    entregados = [];
    await tester.pumpWidget(
      MaterialApp(
        home: LectorQrPage(
          servicio: ServicioQrDispositivo(),
          alDetectar: entregados.add,
        ),
      ),
    );
    return tester.widget<MobileScanner>(find.byType(MobileScanner)).onDetect!;
  }

  BarcodeCapture captura(List<String?> valores) => BarcodeCapture(
        barcodes: [for (final v in valores) Barcode(displayValue: v)],
      );

  testWidgets('explica qué hacer y entrega el código normalizado',
      (tester) async {
    final onDetect = await montar(tester);

    expect(find.text('Escanear código'), findsOneWidget);
    expect(
        find.textContaining('código de barras del producto'), findsOneWidget);

    onDetect(captura(['  7501055363057 ']));
    expect(entregados, ['7501055363057']);

    onDetect(captura(['abc-123']));
    expect(entregados, ['7501055363057', 'ABC-123']);
  });

  testWidgets('salta los inválidos y entrega solo el primero válido',
      (tester) async {
    final onDetect = await montar(tester);

    onDetect(captura(
        [null, '', 'x', 'https://evil.test/?a=1', 'SKU-001', 'SKU-002']));

    expect(entregados, ['SKU-001']);
  });

  testWidgets('si ningún código sirve no entrega nada', (tester) async {
    final onDetect = await montar(tester);

    onDetect(captura([null, '   ', 'ab', '<script>', 'x' * 41]));
    onDetect(captura([]));

    expect(entregados, isEmpty);
  });

  group('#108 si la cámara falla lo explica en español', () {
    Future<int> mostrarError(
      WidgetTester tester,
      MobileScannerErrorCode codigo,
    ) async {
      var ajustes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: LectorQrPage(
            servicio: ServicioQrDispositivo(),
            alDetectar: (_) {},
            abrirAjustes: () async => ajustes++,
          ),
        ),
      );
      final lector = tester.widget<MobileScanner>(find.byType(MobileScanner));
      expect(lector.errorBuilder, isNotNull);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => lector.errorBuilder!(
                context,
                MobileScannerException(errorCode: codigo),
              ),
            ),
          ),
        ),
      );
      if (find.text('Abrir ajustes').evaluate().isNotEmpty) {
        await tester.tap(find.text('Abrir ajustes'));
        await tester.pump();
      }
      return ajustes;
    }

    testWidgets('permiso negado: explica y ofrece «Abrir ajustes»',
        (tester) async {
      final ajustes = await mostrarError(
        tester,
        MobileScannerErrorCode.permissionDenied,
      );

      expect(
          find.textContaining('permiso para usar la cámara'), findsOneWidget);
      expect(find.textContaining('escribe el producto'), findsOneWidget);
      expect(ajustes, 1);
    });

    testWidgets('otro error: mensaje en español, sin detalles técnicos',
        (tester) async {
      await mostrarError(tester, MobileScannerErrorCode.genericError);

      expect(find.textContaining('No pudimos abrir la cámara'), findsOneWidget);
      expect(find.textContaining('genericError'), findsNothing);
    });
  });
}
