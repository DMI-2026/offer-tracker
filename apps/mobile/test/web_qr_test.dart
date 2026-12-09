// O2 en el diseño de la web: el lector explica la cámara antes de abrirse,
// maneja los tres estados del permiso con alternativa y solo acepta códigos
// válidos, ya normalizados. Solo dobles: no se abre la cámara real.

import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/capacidades/servicio_qr.dart';
import 'package:cazaofertas/web/qr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'capacidades/fakes_capacidades.dart';

const _explicacion = 'Usamos la cámara sólo para leer el código de barras del '
    'producto y anotarlo en la descripción. No tomamos ni guardamos fotos. '
    'Si la niegas, puedes escribir los datos a mano.';
const _alternativa =
    'Puedes escribir el nombre o el código a mano en el buscador.';

class _Banco {
  _Banco(EstadoPermiso estado) : foto = FotoFalsa(estado: estado);

  final FotoFalsa foto;
  int lectoresAbiertos = 0;
  String? entregado;
  bool terminado = false;

  Future<void> montar(
    WidgetTester tester, {
    String? codigoDelLector,
    bool lectorReal = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                entregado = await escanearCodigo(
                  context,
                  foto: foto,
                  qr: ServicioQrDispositivo(),
                  abrirLector: lectorReal
                      ? null
                      : (_, __, ___) async {
                          lectoresAbiertos++;
                          return codigoDelLector;
                        },
                );
                terminado = true;
              },
              child: const Text('escanear'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('escanear'));
    await tester.pumpAndSettle();
  }
}

BarcodeCapture _captura(List<String?> valores) => BarcodeCapture(
      barcodes: [for (final v in valores) Barcode(rawValue: v)],
    );

void main() {
  testWidgets('concedido: no repite la explicación y abre el lector',
      (tester) async {
    final banco = _Banco(EstadoPermiso.concedido);
    await banco.montar(tester, codigoDelLector: 'SKU-001');

    expect(find.text(_explicacion), findsNothing);
    expect(banco.lectoresAbiertos, 1);
    expect(banco.entregado, 'SKU-001');
  });

  testWidgets('sin conceder: explica la cámara antes de pedirla',
      (tester) async {
    final banco = _Banco(EstadoPermiso.denegado);
    await banco.montar(tester, codigoDelLector: 'SKU-001');

    expect(find.text('Usar la cámara para escanear'), findsOneWidget);
    expect(find.text(_explicacion), findsOneWidget);
    expect(banco.foto.solicitudes, 0);
    expect(banco.lectoresAbiertos, 0);
  });

  testWidgets('denegado: da la alternativa y no abre la cámara',
      (tester) async {
    final banco = _Banco(EstadoPermiso.denegado);
    await banco.montar(tester, codigoDelLector: 'SKU-001');

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(banco.foto.solicitudes, 1);
    expect(banco.lectoresAbiertos, 0);
    expect(find.text(_alternativa), findsOneWidget);
    expect(banco.entregado, isNull);
    expect(banco.terminado, isTrue);
  });

  testWidgets('rechaza la explicación: no pide permiso y da la alternativa',
      (tester) async {
    final banco = _Banco(EstadoPermiso.denegado);
    await banco.montar(tester, codigoDelLector: 'SKU-001');

    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();

    expect(banco.foto.solicitudes, 0);
    expect(banco.lectoresAbiertos, 0);
    expect(find.text(_alternativa), findsOneWidget);
  });

  testWidgets('denegado para siempre: ofrece abrir Ajustes y la alternativa',
      (tester) async {
    final banco = _Banco(EstadoPermiso.denegadoPermanentemente);
    await banco.montar(tester, codigoDelLector: 'SKU-001');

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Permiso bloqueado'), findsOneWidget);
    await tester.tap(find.text('Abrir ajustes'));
    await tester.pumpAndSettle();

    expect(banco.foto.ajustesAbiertos, 1);
    expect(banco.lectoresAbiertos, 0);
    expect(find.text(_alternativa), findsOneWidget);
  });

  group('el lector valida y normaliza', () {
    Future<void Function(BarcodeCapture)> abrir(
      WidgetTester tester,
      _Banco banco,
    ) async {
      await banco.montar(tester, lectorReal: true);
      return tester.widget<MobileScanner>(find.byType(MobileScanner)).onDetect!;
    }

    testWidgets('un código inválido no cierra el lector y avisa',
        (tester) async {
      final banco = _Banco(EstadoPermiso.concedido);
      final onDetect = await abrir(tester, banco);

      onDetect(_captura(['x', 'https://evil.test/?a=1', '<script>']));
      await tester.pumpAndSettle();

      expect(find.byType(MobileScanner), findsOneWidget);
      expect(banco.terminado, isFalse);
      expect(find.textContaining('no es válido'), findsOneWidget);
    });

    testWidgets('uno válido se normaliza y cierra el lector', (tester) async {
      final banco = _Banco(EstadoPermiso.concedido);
      final onDetect = await abrir(tester, banco);

      onDetect(_captura(['  abc-123 ', 'SKU-002']));
      onDetect(_captura(['otro-999']));
      await tester.pumpAndSettle();

      expect(banco.terminado, isTrue);
      expect(banco.entregado, 'ABC-123');
      expect(find.byType(MobileScanner), findsNothing);
    });

    testWidgets('el botón de cerrar devuelve null', (tester) async {
      final banco = _Banco(EstadoPermiso.concedido);
      await abrir(tester, banco);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(banco.terminado, isTrue);
      expect(banco.entregado, isNull);
    });
  });
}
