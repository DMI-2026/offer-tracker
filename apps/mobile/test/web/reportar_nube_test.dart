import 'dart:convert';
import 'dart:io';

import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/capacidades/servicio_foto.dart';
import 'package:cazaofertas/core/validacion_imagen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import '../capacidades/fakes_capacidades.dart';
import 'entorno_reportes.dart';

class _PickerFalso extends Fake implements ImagePicker {
  _PickerFalso(this.ruta);

  final String ruta;
  double? maxWidth;
  int? calidad;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.maxWidth = maxWidth;
    calidad = imageQuality;
    return XFile(ruta);
  }
}

Future<void> guardarReporte(WidgetTester tester) => tocarTexto(
      tester,
      'Guardar reporte',
    );

void main() {
  group('P1 foto de «Reportar precio» (D-17)', () {
    test('al elegirla se reduce a 1024 px y calidad 60', () async {
      final dir = Directory.systemTemp.createTempSync('foto_web');
      addTearDown(() => dir.deleteSync(recursive: true));
      final archivo = File('${dir.path}${Platform.pathSeparator}f.jpg')
        ..writeAsBytesSync(jpegDePrueba());
      final picker = _PickerFalso(archivo.path);

      final foto = await ServicioFotoDispositivo(
        picker: picker,
      ).elegirDeGaleria();

      expect(foto, isNotNull);
      expect(picker.maxWidth, 1024);
      expect(picker.calidad, 60);
    });

    test('una foto de más de 300 000 bytes se rechaza con el mensaje',
        () async {
      final dir = Directory.systemTemp.createTempSync('foto_web');
      addTearDown(() => dir.deleteSync(recursive: true));
      final archivo = File('${dir.path}${Platform.pathSeparator}grande.jpg')
        ..writeAsBytesSync(jpegDePrueba(bytes: 300001));
      final servicio = ServicioFotoDispositivo(
        picker: _PickerFalso(archivo.path),
      );

      expect(await servicio.elegirDeGaleria(), isNull);
      expect(
        servicio.ultimoError,
        'La foto pesa demasiado; acércate más o elige otra',
      );
    });

    testWidgets(
        'sube la foto a fotos/{id} con exactamente 4 campos y marca '
        'con_foto', (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Tomar foto');
      expect(find.byKey(const Key('vista-previa-foto')), findsOneWidget);
      await guardarReporte(tester);

      final reporte =
          await entorno.db.collection('reportes').doc('${uidPrueba}_0').get();
      expect(reporte.exists, isTrue);
      expect(reporte.data()!['con_foto'], isTrue);
      expect(reporte.data()!['uid'], uidPrueba);

      final foto =
          await entorno.db.collection('fotos').doc('${uidPrueba}_0').get();
      expect(foto.data()!.keys.toSet(), {'uid', 'datos', 'tipo', 'creado'});
      expect(foto.data()!['uid'], uidPrueba);
      expect(foto.data()!['tipo'], 'image/jpeg');
      expect(foto.data()!['datos'], base64Encode(entorno.fotos.bytes));
      expect(foto.data()!['datos'], isNot(startsWith('data:')));
      expect(entorno.fotos.rutasRecibidas, [FotoFalsa.foto.ruta]);
      expect(find.text('Reporte guardado.'), findsWidgets);
    });

    testWidgets(
        'una foto rechazada por pesada avisa y el reporte sale sin foto',
        (tester) async {
      final entorno = EntornoReportes(foto: FotoFalsa(devolverFoto: false));
      entorno.foto.ultimoError = mensajeFotoPesada;
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Galería');
      expect(
        find.text('La foto pesa demasiado; acércate más o elige otra'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('vista-previa-foto')), findsNothing);

      await guardarReporte(tester);
      final reporte =
          await entorno.db.collection('reportes').doc('${uidPrueba}_0').get();
      expect(reporte.data()!['con_foto'], isFalse);
      expect((await entorno.db.collection('fotos').get()).docs, isEmpty);
    });

    testWidgets('si la foto falla al subir, el reporte se conserva y se avisa',
        (tester) async {
      final entorno = EntornoReportes();
      entorno.fotos.fallarSubida = true;
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Galería');
      await guardarReporte(tester);

      final reporte =
          await entorno.db.collection('reportes').doc('${uidPrueba}_0').get();
      expect(reporte.exists, isTrue);
      expect(reporte.data()!['con_foto'], isFalse);
      expect((await entorno.db.collection('fotos').get()).docs, isEmpty);
      expect(
        find.textContaining(
            'Guardamos el reporte, pero la foto no se pudo subir'),
        findsWidgets,
      );
    });

    testWidgets('si una foto pasa el tope en la subida, se conserva el reporte',
        (tester) async {
      final entorno = EntornoReportes(bytesFoto: jpegDePrueba(bytes: 300001));
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Galería');
      await guardarReporte(tester);

      expect(
        (await entorno.db.collection('reportes').get()).docs,
        hasLength(1),
      );
      expect((await entorno.db.collection('fotos').get()).docs, isEmpty);
      expect(
        find.textContaining(
            'Guardamos el reporte, pero la foto no se pudo subir'),
        findsWidgets,
      );
    });
  });

  group('P1 permiso de cámara: tres estados y alternativa', () {
    testWidgets('concedido: abre la cámara sin repetir la explicación',
        (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Tomar foto');

      expect(find.text('Usar la cámara'), findsNothing);
      expect(find.byKey(const Key('vista-previa-foto')), findsOneWidget);
    });

    testWidgets('denegado: explica, avisa y deja la galería', (tester) async {
      final entorno = EntornoReportes(
        foto: FotoFalsa(estado: EstadoPermiso.denegado),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Tomar foto');
      expect(find.text('Usar la cámara'), findsOneWidget);
      expect(find.textContaining('solo tú la ves'), findsOneWidget);
      await tocarTexto(tester, 'Continuar');

      expect(entorno.foto.solicitudes, 1);
      expect(find.text('Permiso bloqueado'), findsNothing);
      expect(
        find.text(
            'Sin permiso de cámara: puedes elegir una foto de la galería.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('vista-previa-foto')), findsNothing);

      await tocarTexto(tester, 'Galería');
      expect(find.byKey(const Key('vista-previa-foto')), findsOneWidget);
    });

    testWidgets('denegado para siempre: «Permiso bloqueado» con Abrir ajustes',
        (tester) async {
      final entorno = EntornoReportes(
        foto: FotoFalsa(estado: EstadoPermiso.denegadoPermanentemente),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Tomar foto');
      await tocarTexto(tester, 'Continuar');
      expect(find.text('Permiso bloqueado'), findsOneWidget);
      await tocarTexto(tester, 'Abrir ajustes');

      expect(entorno.foto.ajustesAbiertos, 1);
      expect(find.byKey(const Key('vista-previa-foto')), findsNothing);
    });

    testWidgets('«Ahora no» no pide el permiso al sistema', (tester) async {
      final entorno = EntornoReportes(
        foto: FotoFalsa(estado: EstadoPermiso.denegado),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Tomar foto');
      await tocarTexto(tester, 'Ahora no');

      expect(entorno.foto.solicitudes, 0);
    });
  });

  group('P2 ubicación del reporte', () {
    testWidgets(
        'concedido: usa la zona cercana y guarda coordenadas a 3 '
        'decimales', (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Usar mi ubicación');
      expect(find.text('Cercana a mi ubicación'), findsOneWidget);
      expect(find.text('Ubicación lista.'), findsOneWidget);
      await guardarReporte(tester);

      final datos =
          (await entorno.db.collection('reportes').doc('${uidPrueba}_0').get())
              .data()!;
      expect(datos['zona'], 'Cercana a mi ubicación');
      expect(datos['latitud'], 19.7);
      expect(datos['longitud'], -101.2);
    });

    testWidgets('denegado: explica y queda la zona de la lista',
        (tester) async {
      final entorno = EntornoReportes(
        ubicacion: UbicacionFalsa(estadoPermiso: EstadoPermiso.denegado),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Usar mi ubicación');
      expect(find.text('Usar tu ubicación'), findsOneWidget);
      await tocarTexto(tester, 'Continuar');

      expect(entorno.ubicacion.solicitudes, 1);
      expect(
        find.text('Sin ubicación: elige una zona de la lista.'),
        findsOneWidget,
      );
      await guardarReporte(tester);
      final datos =
          (await entorno.db.collection('reportes').doc('${uidPrueba}_0').get())
              .data()!;
      expect(datos['zona'], 'Centro');
      expect(datos['latitud'], isNull);
    });

    testWidgets('denegado para siempre: ofrece Abrir ajustes', (tester) async {
      final entorno = EntornoReportes(
        ubicacion: UbicacionFalsa(
          estadoPermiso: EstadoPermiso.denegadoPermanentemente,
        ),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Usar mi ubicación');
      await tocarTexto(tester, 'Continuar');

      expect(find.text('Permiso bloqueado'), findsOneWidget);
      expect(find.text('Abrir ajustes'), findsOneWidget);
    });

    testWidgets('servicio apagado: avisa y deja elegir la zona a mano',
        (tester) async {
      final entorno = EntornoReportes(
        ubicacion: UbicacionFalsa(gpsActivo: false),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Usar mi ubicación');
      expect(find.text('Ubicación desactivada'), findsOneWidget);
      await tocarTexto(tester, 'Elegir zona');

      expect(find.text('Ubicación lista.'), findsNothing);
      await tester.tap(find.byKey(const Key('zona-reporte')));
      await tester.pumpAndSettle();
      expect(find.text('Norte'), findsOneWidget);
      await tester.tap(find.text('Norte').last);
      await tester.pumpAndSettle();
      await guardarReporte(tester);

      final datos =
          (await entorno.db.collection('reportes').doc('${uidPrueba}_0').get())
              .data()!;
      expect(datos['zona'], 'Norte');
    });
  });

  group('O1 biometría antes de publicar', () {
    testWidgets('si se deniega, no se publica nada', (tester) async {
      final entorno = EntornoReportes(
        biometria: BiometriaFalsa(resultado: false),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await tocarTexto(tester, 'Tomar foto');
      await guardarReporte(tester);

      expect(entorno.biometria.llamadas, 1);
      expect(
        find.text('La confirmación biométrica no se completó.'),
        findsOneWidget,
      );
      expect((await entorno.db.collection('reportes').get()).docs, isEmpty);
      expect((await entorno.db.collection('fotos').get()).docs, isEmpty);
    });

    testWidgets('si se confirma, se publica', (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await guardarReporte(tester);

      expect(entorno.biometria.llamadas, 1);
      expect(
          (await entorno.db.collection('reportes').get()).docs, hasLength(1));
    });

    testWidgets('sin biometría se pide un diálogo de respaldo', (tester) async {
      final entorno = EntornoReportes(
        biometria: BiometriaFalsa(hayBiometria: false),
      );
      await montarApp(tester, entorno);
      await abrirReportar(tester);

      await guardarReporte(tester);
      expect(find.text('¿Guardar este reporte?'), findsOneWidget);
      await tocarTexto(tester, 'Revisar');
      expect((await entorno.db.collection('reportes').get()).docs, isEmpty);

      await guardarReporte(tester);
      await tocarTexto(tester, 'Guardar');
      expect(entorno.biometria.llamadas, 0);
      expect(
          (await entorno.db.collection('reportes').get()).docs, hasLength(1));
    });
  });
}
