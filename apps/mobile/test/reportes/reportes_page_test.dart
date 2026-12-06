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
    correoVerificado: true,
  );

  Widget montar({
    required ReportesController controller,
    required FotoFalsa foto,
    UsuarioSesion sesion = usuario,
    Future<String> Function()? onReenviar,
    Future<String> Function()? onComprobar,
  }) {
    return MaterialApp(
      home: ReportesPage(
        controller: controller,
        usuario: sesion,
        onReenviarVerificacion: onReenviar,
        onComprobarVerificacion: onComprobar,
        foto: foto,
        ubicacion: UbicacionFalsa(),
        biometria: BiometriaFalsa(hayBiometria: false),
        compartir: CompartirFalso(),
        contacto: ContactoFalso(),
        qr: QrFalso(),
      ),
    );
  }

  testWidgets('muestra el formulario y los botones de capacidad', (
    tester,
  ) async {
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(),
      fotos: AlmacenFotosFalso(),
      uid: usuario.id,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(montar(controller: controller, foto: FotoFalsa()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reporte-producto')), findsOneWidget);
    expect(find.byKey(const Key('reporte-tienda')), findsOneWidget);
    expect(find.byKey(const Key('reporte-precio')), findsOneWidget);
    expect(find.byKey(const Key('reporte-camara')), findsOneWidget);
    expect(find.byKey(const Key('reporte-galeria')), findsOneWidget);
    expect(find.byKey(const Key('reporte-ubicacion')), findsOneWidget);
    expect(find.byKey(const Key('reporte-escanear')), findsOneWidget);
    expect(find.byKey(const Key('reporte-confirmo')), findsOneWidget);
  });

  testWidgets('permiso bloqueado explica cómo activarlo y ofrece alternativa', (
    tester,
  ) async {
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

  group('#39 correo sin verificar', () {
    final sinVerificar = usuario.conCorreoVerificado(false);

    testWidgets('con correo verificado no se muestra el aviso', (
      tester,
    ) async {
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(),
        fotos: AlmacenFotosFalso(),
        uid: usuario.id,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        montar(controller: controller, foto: FotoFalsa()),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('aviso-verificar-correo')), findsNothing);
      final guardar = tester.widget<FilledButton>(
        find.byKey(const Key('reporte-guardar')),
      );
      expect(guardar.onPressed, isNotNull);
    });

    testWidgets('explica el bloqueo y desactiva Guardar reporte', (
      tester,
    ) async {
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(),
        fotos: AlmacenFotosFalso(),
        uid: usuario.id,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        montar(controller: controller, foto: FotoFalsa(), sesion: sinVerificar),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('aviso-verificar-correo')), findsOneWidget);
      expect(find.text('Verifica tu correo para publicar'), findsOneWidget);
      expect(
        find.textContaining('Te enviamos un enlace a usuario@example.com.'),
        findsOneWidget,
      );
      final guardar = tester.widget<FilledButton>(
        find.byKey(const Key('reporte-guardar')),
      );
      expect(guardar.onPressed, isNull);
    });

    testWidgets('los botones del aviso llaman a reenviar y comprobar', (
      tester,
    ) async {
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(),
        fotos: AlmacenFotosFalso(),
        uid: usuario.id,
      );
      addTearDown(controller.dispose);
      var reenvios = 0;
      var comprobaciones = 0;

      await tester.pumpWidget(
        montar(
          controller: controller,
          foto: FotoFalsa(),
          sesion: sinVerificar,
          onReenviar: () async {
            reenvios++;
            return 'Te enviamos un nuevo enlace a usuario@example.com.';
          },
          onComprobar: () async {
            comprobaciones++;
            return 'Todavía no vemos tu correo verificado.';
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('verificacion-reenviar')));
      await tester.pumpAndSettle();
      expect(reenvios, 1);
      expect(
        find.text('Te enviamos un nuevo enlace a usuario@example.com.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('verificacion-comprobar')));
      await tester.pumpAndSettle();
      expect(comprobaciones, 1);
      expect(
        find.text('Todavía no vemos tu correo verificado.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'un error inesperado muestra un mensaje genérico y '
        'deja los botones usables', (tester) async {
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(),
        fotos: AlmacenFotosFalso(),
        uid: usuario.id,
      );
      addTearDown(controller.dispose);
      var intentos = 0;

      await tester.pumpWidget(
        montar(
          controller: controller,
          foto: FotoFalsa(),
          sesion: sinVerificar,
          onComprobar: () async {
            intentos++;
            throw StateError('fallo inesperado');
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('verificacion-comprobar')));
      await tester.pumpAndSettle();
      expect(
        find.text('No pudimos completar la operación. Intenta de nuevo.'),
        findsOneWidget,
      );
      final boton = tester.widget<FilledButton>(
        find.byKey(const Key('verificacion-comprobar')),
      );
      expect(boton.onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('verificacion-comprobar')));
      await tester.pumpAndSettle();
      expect(intentos, 2);
    });
  });
}
