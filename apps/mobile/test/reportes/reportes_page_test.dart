import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/reportes/reportes_controller.dart';
import 'package:cazaofertas/reportes/reportes_page.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../capacidades/fakes_capacidades.dart';
import 'fakes_reportes.dart';

void main() {
  const usuario = UsuarioSesion(
    id: 'uid-1',
    correo: 'usuario@example.com',
    nombre: 'Usuario',
  );

  Widget montar({
    required ReportesController controller,
    required FotoFalsa foto,
  }) {
    return MaterialApp(
      home: ReportesPage(
        controller: controller,
        usuario: usuario,
        foto: foto,
        ubicacion: UbicacionFalsa(),
        biometria: BiometriaFalsa(hayBiometria: false),
        compartir: CompartirFalso(),
        contacto: ContactoFalso(),
        qr: QrFalso(),
      ),
    );
  }

  testWidgets('muestra el formulario y los botones de capacidad',
      (tester) async {
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(),
      fotos: AlmacenFotosFalso(),
      uid: usuario.id,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(montar(
      controller: controller,
      foto: FotoFalsa(),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reporte-producto')), findsOneWidget);
    expect(find.byKey(const Key('reporte-tienda')), findsOneWidget);
    expect(find.byKey(const Key('reporte-precio')), findsOneWidget);
    expect(find.byKey(const Key('reporte-camara')), findsOneWidget);
    expect(find.byKey(const Key('reporte-galeria')), findsOneWidget);
    expect(find.byKey(const Key('reporte-ubicacion')), findsOneWidget);
    expect(find.byKey(const Key('reporte-escanear')), findsOneWidget);
    expect(find.byKey(const Key('reporte-pin')), findsOneWidget);
  });

  testWidgets('permiso bloqueado explica cómo activarlo y ofrece alternativa',
      (tester) async {
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(),
      fotos: AlmacenFotosFalso(),
      uid: usuario.id,
    );
    addTearDown(controller.dispose);
    final foto = FotoFalsa(
      estado: EstadoPermiso.denegadoPermanentemente,
      devolverFoto: false,
    );

    await tester.pumpWidget(montar(controller: controller, foto: foto));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reporte-camara')));
    await tester.pumpAndSettle();

    expect(find.text('Usar la cámara'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Permiso bloqueado'), findsOneWidget);
    expect(find.text('Abrir ajustes'), findsOneWidget);
    expect(find.byKey(const Key('reporte-galeria')), findsOneWidget);
  });
}
