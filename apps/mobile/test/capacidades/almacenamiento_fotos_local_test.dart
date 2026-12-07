import 'dart:io';

import 'package:cazaofertas/capacidades/servicio_foto.dart';
import 'package:cazaofertas/core/validacion_imagen.dart';
import 'package:flutter_test/flutter_test.dart';

/// D-13: la foto del reporte se guarda solo en el directorio privado de la
/// app. Aquí se usa un directorio temporal en lugar de
/// `getApplicationDocumentsDirectory()`.
void main() {
  late Directory raiz;
  late Directory base;
  late AlmacenamientoFotosLocal almacen;
  late String jpeg;

  setUp(() {
    raiz = Directory.systemTemp.createTempSync('fotos_local_test');
    base = Directory('${raiz.path}${Platform.pathSeparator}app')..createSync();
    almacen = AlmacenamientoFotosLocal(directorioBase: () async => base);
    jpeg = '${raiz.path}${Platform.pathSeparator}seleccion.jpg';
    File(jpeg).writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
  });

  tearDown(() => raiz.deleteSync(recursive: true));

  String rutaEsperada(String uid, String id) => [
        base.path,
        'fotos_reportes',
        uid,
        '$id.jpg',
      ].join(Platform.pathSeparator);

  test('guardar copia la foto a fotos_reportes/{uid}/{id}.jpg', () async {
    await almacen.guardar(uid: 'uid-1', reporteId: 'r-1', ruta: jpeg);

    final guardada = File(rutaEsperada('uid-1', 'r-1'));
    expect(guardada.existsSync(), isTrue);
    expect(guardada.readAsBytesSync(), File(jpeg).readAsBytesSync());
    expect(await almacen.existe(uid: 'uid-1', reporteId: 'r-1'), isTrue);
    expect(
      await almacen.leer(uid: 'uid-1', reporteId: 'r-1'),
      File(jpeg).readAsBytesSync(),
    );
  });

  test('borrar elimina el archivo y después no existe', () async {
    await almacen.guardar(uid: 'uid-1', reporteId: 'r-1', ruta: jpeg);

    await almacen.borrar(uid: 'uid-1', reporteId: 'r-1');

    expect(File(rutaEsperada('uid-1', 'r-1')).existsSync(), isFalse);
    expect(await almacen.existe(uid: 'uid-1', reporteId: 'r-1'), isFalse);
    expect(await almacen.leer(uid: 'uid-1', reporteId: 'r-1'), isNull);
    // Borrar algo que no está no falla.
    await almacen.borrar(uid: 'uid-1', reporteId: 'r-1');
  });

  test('la foto de una cuenta no aparece con otro uid', () async {
    await almacen.guardar(uid: 'uid-1', reporteId: 'r-1', ruta: jpeg);

    expect(await almacen.existe(uid: 'uid-2', reporteId: 'r-1'), isFalse);
    expect(await almacen.leer(uid: 'uid-2', reporteId: 'r-1'), isNull);
  });

  test('un archivo que no es imagen se rechaza y no se guarda', () async {
    final falso = '${raiz.path}${Platform.pathSeparator}falso.jpg';
    File(falso).writeAsStringSync('<html>no soy una imagen</html>');

    await expectLater(
      almacen.guardar(uid: 'uid-1', reporteId: 'r-1', ruta: falso),
      throwsA(isA<ImagenInvalidaException>()),
    );
    expect(await almacen.existe(uid: 'uid-1', reporteId: 'r-1'), isFalse);
  });

  group('ids inválidos no generan rutas fuera del directorio', () {
    const invalidos = [
      '',
      '..',
      '../r-1',
      '..\\r-1',
      'a/b',
      'a\\b',
      '/etc/passwd',
      'C:',
      'r 1',
      'r-1.jpg',
    ];

    for (final id in invalidos) {
      test('«$id»', () async {
        expect(() => segmentosFotoLocal('uid-1', id), throwsArgumentError);
        expect(() => segmentosFotoLocal(id, 'r-1'), throwsArgumentError);
        await expectLater(
          almacen.guardar(uid: 'uid-1', reporteId: id, ruta: jpeg),
          throwsArgumentError,
        );
        await expectLater(
          almacen.guardar(uid: id, reporteId: 'r-1', ruta: jpeg),
          throwsArgumentError,
        );
      });
    }

    test('no se escribió nada fuera de fotos_reportes', () async {
      for (final id in invalidos) {
        try {
          await almacen.guardar(uid: 'uid-1', reporteId: id, ruta: jpeg);
        } on ArgumentError {
          // Esperado.
        }
      }
      final fuera = raiz
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.path)
          .where((ruta) => ruta != jpeg);
      expect(fuera, isEmpty);
    });
  });

  test('un uid de Firebase y un UUID v4 son ids válidos', () {
    expect(
      segmentosFotoLocal(
        'aB3dE5fG7hJ9kL1mN3pQ5rS7tU9',
        '1b9d6bcd-bbfd-4b2d-9b5d-ab8dfbbd4bed',
      ),
      [
        'fotos_reportes',
        'aB3dE5fG7hJ9kL1mN3pQ5rS7tU9',
        '1b9d6bcd-bbfd-4b2d-9b5d-ab8dfbbd4bed.jpg',
      ],
    );
  });
}
