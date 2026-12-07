import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/reportes/reporte.dart';
import 'package:cazaofertas/reportes/reportes_controller.dart';
import 'package:cazaofertas/reportes/reportes_page.dart';
import 'package:cazaofertas/reportes/repositorio_reportes.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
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
    ContactoFalso? contacto,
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
        contacto: contacto ?? ContactoFalso(),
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

  testWidgets(
      'D-13: con foto de la galería, guardar la deja en el teléfono y no '
      'envía foto_url a Firestore', (tester) async {
    final db = FakeFirebaseFirestore();
    final fotos = AlmacenFotosFalso();
    final controller = ReportesController(
      repositorio: FirestoreReportesRepository(firestore: db),
      fotos: fotos,
      uid: usuario.id,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(montar(controller: controller, foto: FotoFalsa()));
    await tester.pumpAndSettle();

    expect(find.text('Tomar foto'), findsOneWidget);
    expect(find.text('Elegir de galería'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('reporte-producto')), 'Café de grano');
    await tester.enterText(find.byKey(const Key('reporte-tienda')), 'Soriana');
    await tester.enterText(find.byKey(const Key('reporte-precio')), '159');
    await tester.ensureVisible(find.byKey(const Key('reporte-galeria')));
    await tester.tap(find.byKey(const Key('reporte-galeria')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reporte-vista-previa')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('reporte-confirmo')));
    await tester.tap(find.byKey(const Key('reporte-confirmo')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('reporte-guardar')));
    await tester.tap(find.byKey(const Key('reporte-guardar')));
    await tester.pumpAndSettle();
    expect(find.text('Reporte guardado en la nube.'), findsOneWidget);
    // La confirmación animada se cierra sola.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final guardados = await db.collection('reportes').get();
    expect(guardados.docs, hasLength(1));
    final documento = guardados.docs.single;
    expect(documento.data()['producto'], 'Café de grano');
    expect(documento.data().containsKey('foto_url'), isFalse);
    expect(fotos.guardadas, ['uid-1/${documento.id}']);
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

  group('diálogos con campos de texto', () {
    const reporte = Reporte(
      id: 'r1',
      uid: 'uid-1',
      producto: 'Café de grano',
      tienda: 'Soriana',
      precioCentavos: 15900,
      descripcion: '',
      zona: 'Centro',
      creado: '2026-12-05T10:00:00.000Z',
    );

    Future<(ReportesController, RepositorioReportesFalso)> abrirMenu(
      WidgetTester tester, {
      ContactoFalso? contacto,
    }) async {
      final repositorio = RepositorioReportesFalso(iniciales: [reporte]);
      final controller = ReportesController(
        repositorio: repositorio,
        fotos: AlmacenFotosFalso(),
        uid: usuario.id,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        montar(controller: controller, foto: FotoFalsa(), contacto: contacto),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('reporte-r1')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('acciones-r1')));
      await tester.pumpAndSettle();
      return (controller, repositorio);
    }

    testWidgets(
        'editar guarda y cierra el diálogo sin usar un controlador liberado', (
      tester,
    ) async {
      final (_, repositorio) = await abrirMenu(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('editar-tienda')), 'Walmart');
      await tester.enterText(find.byKey(const Key('editar-precio')), '149');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(repositorio.llamadasActualizar, 1);
      expect(repositorio.reportes.single.tienda, 'Walmart');
      expect(repositorio.reportes.single.precioCentavos, 14900);
      expect(find.text('Reporte actualizado.'), findsOneWidget);
    });

    testWidgets('editar sin tocar el precio lo conserva', (tester) async {
      final (_, repositorio) = await abrirMenu(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Precio en pesos'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('editar-precio')))
            .controller!
            .text,
        '159',
      );
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(repositorio.reportes.single.precioCentavos, 15900);
    });

    testWidgets('cancelar la edición no actualiza nada', (tester) async {
      final (_, repositorio) = await abrirMenu(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(repositorio.llamadasActualizar, 0);
    });

    testWidgets('WhatsApp abre el chat con el teléfono escrito',
        (tester) async {
      final contacto = ContactoFalso();
      await abrirMenu(tester, contacto: contacto);
      await tester.tap(find.text('Enviar por WhatsApp'));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('whatsapp-telefono')), '5512345678');
      await tester.tap(find.text('Abrir WhatsApp'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(contacto.urls.single.path, '/5512345678');
    });
  });

  group('D-13 ver foto guardada en el teléfono', () {
    Future<AlmacenFotosFalso> abrirMenu(
      WidgetTester tester, {
      required bool conFoto,
    }) async {
      final fotos = AlmacenFotosFalso();
      if (conFoto) fotos.existentes.add('uid-1/r1');
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(
          iniciales: const [
            Reporte(
              id: 'r1',
              uid: 'uid-1',
              producto: 'Café de grano',
              tienda: 'Soriana',
              precioCentavos: 15900,
              descripcion: '',
              zona: 'Centro',
              creado: '2026-12-05T10:00:00.000Z',
            ),
          ],
        ),
        fotos: fotos,
        uid: usuario.id,
      );
      addTearDown(controller.dispose);
      await tester
          .pumpWidget(montar(controller: controller, foto: FotoFalsa()));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('reporte-r1')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('acciones-r1')));
      await tester.pumpAndSettle();
      return fotos;
    }

    testWidgets('con la foto en el teléfono, «Ver foto» la lee y la muestra', (
      tester,
    ) async {
      final fotos = await abrirMenu(tester, conFoto: true);

      await tester.tap(find.text('Ver foto'));
      await tester.pumpAndSettle();

      expect(fotos.leidas, ['uid-1/r1']);
      final imagen =
          tester.widget<Image>(find.byKey(const Key('foto-reporte')));
      expect((imagen.image as MemoryImage).bytes, fotos.bytes);
    });

    testWidgets(
        'sin la foto en este teléfono (otro equipo o reinstalación) no se '
        'ofrece «Ver foto»', (tester) async {
      await abrirMenu(tester, conFoto: false);
      expect(find.text('Ver foto'), findsNothing);
      expect(find.text('Editar'), findsOneWidget);
    });

    testWidgets('si la lectura falla lo explica sin romper', (tester) async {
      final fotos = AlmacenFotosFalso()
        ..existentes.add('uid-1/r1')
        ..fallarLectura = true;
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(
          iniciales: const [
            Reporte(
              id: 'r1',
              uid: 'uid-1',
              producto: 'Café de grano',
              tienda: 'Soriana',
              precioCentavos: 15900,
              descripcion: '',
              zona: 'Centro',
              creado: '2026-12-05T10:00:00.000Z',
            ),
          ],
        ),
        fotos: fotos,
        uid: usuario.id,
      );
      addTearDown(controller.dispose);
      await tester
          .pumpWidget(montar(controller: controller, foto: FotoFalsa()));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('reporte-r1')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('acciones-r1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver foto'));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo cargar la foto.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
