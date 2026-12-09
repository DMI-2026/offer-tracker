import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/reportes/borrador_reporte.dart';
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
    UbicacionFalsa? ubicacion,
    BiometriaFalsa? biometria,
    BorradorReporte? borrador,
    Future<String?> Function(BuildContext)? abrirLector,
  }) {
    return MaterialApp(
      home: ReportesPage(
        controller: controller,
        usuario: sesion,
        onReenviarVerificacion: onReenviar,
        onComprobarVerificacion: onComprobar,
        foto: foto,
        ubicacion: ubicacion ?? UbicacionFalsa(),
        biometria: biometria ?? BiometriaFalsa(hayBiometria: false),
        compartir: CompartirFalso(),
        contacto: contacto ?? ContactoFalso(),
        qr: QrFalso(),
        borrador: borrador,
        abrirLector: abrirLector,
      ),
    );
  }

  ReportesController nuevoController({RepositorioReportesFalso? repositorio}) {
    final controller = ReportesController(
      repositorio: repositorio ?? RepositorioReportesFalso(),
      fotos: AlmacenFotosFalso(),
      uid: usuario.id,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  String texto(WidgetTester tester, String clave) =>
      tester.widget<TextField>(find.byKey(Key(clave))).controller!.text;

  group('#108 O1 sin biometría se confirma con un diálogo', () {
    Future<RepositorioReportesFalso> llenarYGuardar(
      WidgetTester tester, {
      BiometriaFalsa? biometria,
    }) async {
      final repositorio = RepositorioReportesFalso();
      await tester.pumpWidget(
        montar(
          controller: nuevoController(repositorio: repositorio),
          foto: FotoFalsa(),
          biometria: biometria,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reporte-producto')), 'Café');
      await tester.enterText(
          find.byKey(const Key('reporte-tienda')), 'Soriana');
      await tester.enterText(find.byKey(const Key('reporte-precio')), '159');
      await tester.ensureVisible(find.byKey(const Key('reporte-guardar')));
      await tester.tap(find.byKey(const Key('reporte-guardar')));
      await tester.pumpAndSettle();
      return repositorio;
    }

    testWidgets('pregunta antes de guardar y «Revisar» no guarda nada',
        (tester) async {
      final repositorio = await llenarYGuardar(tester);

      expect(find.text('¿Guardar este reporte?'), findsOneWidget);
      expect(find.textContaining('Café · Soriana'), findsOneWidget);
      await tester.tap(find.text('Revisar'));
      await tester.pumpAndSettle();

      expect(repositorio.llamadasCrear, 0);
    });

    testWidgets('al aceptar el diálogo se guarda el reporte', (tester) async {
      final repositorio = await llenarYGuardar(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();

      expect(repositorio.llamadasCrear, 1);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    });

    testWidgets('con biometría se usa la huella y no el diálogo',
        (tester) async {
      final biometria = BiometriaFalsa(hayBiometria: true);
      final repositorio = await llenarYGuardar(tester, biometria: biometria);

      expect(find.text('¿Guardar este reporte?'), findsNothing);
      expect(biometria.llamadas, 1);
      expect(repositorio.llamadasCrear, 1);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    });
  });

  group('#108 O2 escáner', () {
    testWidgets(
        'explica la cámara antes de abrir el lector y el código va a la '
        'descripción, no a «Producto»', (tester) async {
      var lectores = 0;
      await tester.pumpWidget(
        montar(
          controller: nuevoController(),
          foto: FotoFalsa(estado: EstadoPermiso.denegado),
          abrirLector: (_) async {
            lectores++;
            return '7501055363057';
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reporte-producto')), 'Café');

      await tester.tap(find.byKey(const Key('reporte-escanear')));
      await tester.pumpAndSettle();
      expect(find.text('Usar la cámara para escanear'), findsOneWidget);
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();
      expect(lectores, 0);

      // Con el permiso concedido ya no se explica de nuevo.
      await tester.pumpWidget(
        montar(
          controller: nuevoController(),
          foto: FotoFalsa(),
          abrirLector: (_) async {
            lectores++;
            return '7501055363057';
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reporte-producto')), 'Café');
      await tester.tap(find.byKey(const Key('reporte-escanear')));
      await tester.pumpAndSettle();

      expect(find.text('Usar la cámara para escanear'), findsNothing);
      expect(lectores, 1);
      expect(texto(tester, 'reporte-producto'), 'Café');
      expect(texto(tester, 'reporte-descripcion'), 'Código: 7501055363057');
    });

    test('un segundo código reemplaza al anterior en la descripción', () {
      expect(
        ReportesPage.descripcionConCodigo('Caja dañada', 'ABC-123'),
        'Caja dañada · Código: ABC-123',
      );
      expect(
        ReportesPage.descripcionConCodigo(
          'Caja dañada · Código: ABC-123',
          '750',
        ),
        'Caja dañada · Código: 750',
      );
    });
  });

  testWidgets(
      '#108 con el permiso concedido la ubicación no repite la explicación y '
      'la zona dice «Cercana a mi ubicación»', (tester) async {
    final ubicacion = UbicacionFalsa();
    await tester.pumpWidget(
      montar(
        controller: nuevoController(),
        foto: FotoFalsa(),
        ubicacion: ubicacion,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('reporte-ubicacion')));
    await tester.tap(find.byKey(const Key('reporte-ubicacion')));
    await tester.pumpAndSettle();

    expect(find.text('Usar tu ubicación'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('reporte-zona')),
        matching: find.text('Cercana a mi ubicación'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sin permiso de ubicación sí se explica antes de pedirlo',
      (tester) async {
    await tester.pumpWidget(
      montar(
        controller: nuevoController(),
        foto: FotoFalsa(),
        ubicacion: UbicacionFalsa(estadoPermiso: EstadoPermiso.denegado),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('reporte-ubicacion')));
    await tester.tap(find.byKey(const Key('reporte-ubicacion')));
    await tester.pumpAndSettle();

    expect(find.text('Usar tu ubicación'), findsOneWidget);
  });

  testWidgets('#108 «Reportar esta oferta» llega con producto, tienda y precio',
      (tester) async {
    await tester.pumpWidget(
      montar(
        controller: nuevoController(),
        foto: FotoFalsa(),
        borrador: const BorradorReporte(
          producto: 'Audífonos Sony WH-CH520',
          tienda: 'Amazon',
          precioCentavos: 49950,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(texto(tester, 'reporte-producto'), 'Audífonos Sony WH-CH520');
    expect(texto(tester, 'reporte-tienda'), 'Amazon');
    expect(texto(tester, 'reporte-precio'), '499.50');
  });

  testWidgets(
      '#108 los reportes son privados y no se muestran códigos de '
      'rúbrica', (tester) async {
    await tester.pumpWidget(
      montar(controller: nuevoController(), foto: FotoFalsa()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('solo tú puedes verlos'), findsOneWidget);
    expect(find.textContaining('publicar'), findsNothing);
    expect(find.byTooltip('Escanear código'), findsOneWidget);
    expect(find.textContaining('(O1)'), findsNothing);
    expect(find.textContaining('(O2)'), findsNothing);
  });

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
    // Sin biometría la confirmación es un diálogo al guardar (#108).
    expect(
      find.text('Te pediremos confirmar los datos antes de guardar.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'D-17: con foto de la galería, guardar marca con_foto y sube la foto, '
      'sin enviar foto_url a Firestore', (tester) async {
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
    await tester.ensureVisible(find.byKey(const Key('reporte-guardar')));
    await tester.tap(find.byKey(const Key('reporte-guardar')));
    await tester.pumpAndSettle();
    // Sin biometría se confirma en un diálogo (#108).
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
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
    expect(documento.data()['con_foto'], isTrue);
    expect(fotos.guardadas, ['uid-1/${documento.id}']);
  });

  testWidgets(
      'D-17: si la foto no se sube, el reporte queda guardado y se avisa '
      'cómo reintentar', (tester) async {
    final db = FakeFirebaseFirestore();
    final fotos = AlmacenFotosFalso()..fallarGuardado = true;
    final controller = ReportesController(
      repositorio: FirestoreReportesRepository(firestore: db),
      fotos: fotos,
      uid: usuario.id,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(montar(controller: controller, foto: FotoFalsa()));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('reporte-producto')), 'Café de grano');
    await tester.enterText(find.byKey(const Key('reporte-tienda')), 'Soriana');
    await tester.enterText(find.byKey(const Key('reporte-precio')), '159');
    await tester.ensureVisible(find.byKey(const Key('reporte-galeria')));
    await tester.tap(find.byKey(const Key('reporte-galeria')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('reporte-guardar')));
    await tester.tap(find.byKey(const Key('reporte-guardar')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Guardamos el reporte, pero la foto no se pudo subir. Puedes '
        'editarlo y volver a intentarlo',
      ),
      findsOneWidget,
    );
    expect(find.text('Reporte guardado en la nube.'), findsNothing);
    final guardados = await db.collection('reportes').get();
    expect(guardados.docs.single.data()['con_foto'], isFalse);
    expect(tester.takeException(), isNull);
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
      expect(find.text('Verifica tu correo para guardar'), findsOneWidget);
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

  group('D-17 ver foto de un reporte', () {
    Future<AlmacenFotosFalso> abrirMenu(
      WidgetTester tester, {
      required bool conFoto,
      bool marcaEnReporte = false,
    }) async {
      final fotos = AlmacenFotosFalso();
      if (conFoto) fotos.existentes.add('uid-1/r1');
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(
          iniciales: [
            Reporte(
              id: 'r1',
              uid: 'uid-1',
              producto: 'Café de grano',
              tienda: 'Soriana',
              precioCentavos: 15900,
              descripcion: '',
              zona: 'Centro',
              creado: '2026-12-05T10:00:00.000Z',
              conFoto: marcaEnReporte,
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
        'con con_foto en el reporte se ofrece «Ver foto» aunque no haya copia '
        'en este teléfono (otro equipo o reinstalación)', (tester) async {
      final fotos =
          await abrirMenu(tester, conFoto: false, marcaEnReporte: true);
      // La copia local no está; el almacén combinado descargaría de la nube.
      fotos.existentes.add('uid-1/r1');

      expect(find.text('Ver foto'), findsOneWidget);
      await tester.tap(find.text('Ver foto'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('foto-reporte')), findsOneWidget);
    });

    testWidgets('sin con_foto ni copia local no se ofrece «Ver foto»', (
      tester,
    ) async {
      await abrirMenu(tester, conFoto: false);
      expect(find.text('Ver foto'), findsNothing);
      expect(find.text('Editar'), findsOneWidget);
    });

    testWidgets(
        'editar: «Quitar foto» borra la foto y el reporte queda sin ella', (
      tester,
    ) async {
      final fotos = await abrirMenu(
        tester,
        conFoto: true,
        marcaEnReporte: true,
      );

      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Este reporte tiene foto en tu cuenta.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('editar-foto-quitar')));
      await tester.pumpAndSettle();
      expect(find.text('La foto se quitará al guardar.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();

      expect(fotos.borradas, ['uid-1/r1']);
      expect(find.byKey(const Key('acciones-r1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('acciones-r1')));
      await tester.pumpAndSettle();
      expect(find.text('Ver foto'), findsNothing);
    });

    testWidgets('editar: un reporte antiguo con foto solo local ofrece subirla',
        (
      tester,
    ) async {
      final fotos = await abrirMenu(tester, conFoto: true);

      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      expect(find.text('La foto está solo en este teléfono.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('editar-foto-subir-local')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();

      expect(fotos.subidasLocales, ['uid-1/r1']);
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
