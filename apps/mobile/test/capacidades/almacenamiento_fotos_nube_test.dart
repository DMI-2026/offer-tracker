import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cazaofertas/capacidades/almacenamiento_fotos_nube.dart';
import 'package:cazaofertas/capacidades/servicio_foto.dart';
import 'package:cazaofertas/core/validacion.dart';
import 'package:cazaofertas/core/validacion_imagen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

/// D-17: la foto del reporte vive en `fotos/{reporteId}` de Firestore con
/// exactamente `uid`, `datos` (base64 del JPEG), `tipo` y `creado`.
void main() {
  const uid = 'uid-1';
  const id = 'uid-1_0';

  late Directory raiz;
  late FakeFirebaseFirestore db;
  late AlmacenamientoFotosFirestore nube;
  late AlmacenamientoFotosLocal local;
  late AlmacenamientoFotosCombinado combinado;

  Uint8List jpeg({int bytes = 64}) => Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xE0,
        for (var i = 4; i < bytes; i++) i % 251,
      ]);

  String archivo(String nombre, List<int> contenido) {
    final ruta = '${raiz.path}${Platform.pathSeparator}$nombre';
    File(ruta).writeAsBytesSync(contenido);
    return ruta;
  }

  setUp(() {
    raiz = Directory.systemTemp.createTempSync('fotos_nube_test');
    final base = Directory('${raiz.path}${Platform.pathSeparator}app')
      ..createSync();
    db = FakeFirebaseFirestore();
    nube = AlmacenamientoFotosFirestore(firestore: db);
    local = AlmacenamientoFotosLocal(directorioBase: () async => base);
    combinado = AlmacenamientoFotosCombinado(nube: nube, local: local);
  });

  tearDown(() => raiz.deleteSync(recursive: true));

  group('AlmacenamientoFotosFirestore', () {
    test('guardar escribe fotos/{id} con exactamente los 4 campos', () async {
      final bytes = jpeg();

      await nube.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('foto.jpg', bytes),
      );

      final documento = await db.collection('fotos').doc(id).get();
      expect(documento.exists, isTrue);
      final datos = documento.data()!;
      expect(datos.keys.toSet(), {'uid', 'datos', 'tipo', 'creado'});
      expect(datos['uid'], uid);
      expect(datos['tipo'], 'image/jpeg');
      expect(datos['datos'], base64Encode(bytes));
      expect(datos['datos'] as String, isNot(startsWith('data:')));
      expect(
        datos['creado'],
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}T[0-9:.]{8,15}Z$')),
      );
      // Nada más que la colección `fotos`: sin Storage y sin otros documentos.
      expect((await db.collection('fotos').get()).docs, hasLength(1));
    });

    test('el base64 del tope máximo cabe en el límite de las reglas', () async {
      final bytes = jpeg(bytes: LimitesApp.fotoMaxBytes);

      await nube.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('tope.jpg', bytes),
      );

      final datos =
          (await db.collection('fotos').doc(id).get()).data()!['datos'];
      expect((datos as String).length, lessThanOrEqualTo(450000));
    });

    test('rechaza una foto que pasa del tope sin escribir nada', () async {
      final ruta = archivo(
        'grande.jpg',
        jpeg(bytes: LimitesApp.fotoMaxBytes + 1),
      );

      await expectLater(
        nube.guardar(uid: uid, reporteId: id, ruta: ruta),
        throwsA(
          isA<ImagenInvalidaException>().having(
            (e) => e.mensaje,
            'mensaje',
            'La foto pesa demasiado; acércate más o elige otra',
          ),
        ),
      );
      expect((await db.collection('fotos').get()).docs, isEmpty);
    });

    test('rechaza lo que no es JPEG real (PNG, texto con extensión .jpg)',
        () async {
      final png = archivo('foto.png', [
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0,
        0,
        0,
        0,
      ]);
      final texto =
          archivo('falsa.jpg', utf8.encode('<html>no soy foto</html>'));

      for (final ruta in [png, texto]) {
        await expectLater(
          nube.guardar(uid: uid, reporteId: id, ruta: ruta),
          throwsA(isA<ImagenInvalidaException>()),
        );
      }
      expect((await db.collection('fotos').get()).docs, isEmpty);
    });

    test('leer decodifica el base64; sin documento devuelve null', () async {
      final bytes = jpeg();
      expect(await nube.leer(uid: uid, reporteId: id), isNull);

      await nube.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('foto.jpg', bytes),
      );

      expect(await nube.leer(uid: uid, reporteId: id), bytes);
      expect(await nube.existe(uid: uid, reporteId: id), isTrue);
    });

    test('guardar de nuevo reemplaza la foto (mismo documento)', () async {
      await nube.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('a.jpg', jpeg()),
      );
      final nueva = jpeg(bytes: 128);
      await nube.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('b.jpg', nueva),
      );

      expect((await db.collection('fotos').get()).docs, hasLength(1));
      expect(await nube.leer(uid: uid, reporteId: id), nueva);
    });

    test('borrar elimina el documento', () async {
      await nube.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('foto.jpg', jpeg()),
      );

      await nube.borrar(uid: uid, reporteId: id);

      expect(await nube.existe(uid: uid, reporteId: id), isFalse);
    });

    test('un rechazo de las reglas sube como FirebaseException', () async {
      whenCalling(Invocation.method(#set, null))
          .on(db.collection('fotos').doc(id))
          .thenThrow(
            FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
            ),
          );

      await expectLater(
        nube.guardar(
          uid: uid,
          reporteId: id,
          ruta: archivo('foto.jpg', jpeg()),
        ),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  group('AlmacenamientoFotosCombinado', () {
    test('guardar sube a la nube y deja copia local para ver sin red',
        () async {
      final bytes = jpeg();

      await combinado.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('foto.jpg', bytes),
      );

      expect(await nube.existe(uid: uid, reporteId: id), isTrue);
      expect(await local.existe(uid: uid, reporteId: id), isTrue);
      expect(await combinado.existe(uid: uid, reporteId: id), isTrue);
      expect(await combinado.leer(uid: uid, reporteId: id), bytes);
    });

    test('si la foto no es válida no queda copia local ni documento', () async {
      await expectLater(
        combinado.guardar(
          uid: uid,
          reporteId: id,
          ruta: archivo('grande.jpg', jpeg(bytes: LimitesApp.fotoMaxBytes + 1)),
        ),
        throwsA(isA<ImagenInvalidaException>()),
      );
      expect(await local.existe(uid: uid, reporteId: id), isFalse);
      expect((await db.collection('fotos').get()).docs, isEmpty);
    });

    test('leer descarga de la nube si no hay copia local (otro teléfono)',
        () async {
      final bytes = jpeg();
      await nube.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('foto.jpg', bytes),
      );
      expect(await local.existe(uid: uid, reporteId: id), isFalse);

      expect(await combinado.leer(uid: uid, reporteId: id), bytes);
    });

    test('leer sin copia local ni documento devuelve null', () async {
      expect(await combinado.leer(uid: uid, reporteId: id), isNull);
    });

    test('borrar quita el documento y la copia local', () async {
      await combinado.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('foto.jpg', jpeg()),
      );

      await combinado.borrar(uid: uid, reporteId: id);

      expect(await nube.existe(uid: uid, reporteId: id), isFalse);
      expect(await local.existe(uid: uid, reporteId: id), isFalse);
    });

    test('si la nube falla al borrar, la copia local se borra y el error sube',
        () async {
      await combinado.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('foto.jpg', jpeg()),
      );
      whenCalling(Invocation.method(#delete, null))
          .on(db.collection('fotos').doc(id))
          .thenThrow(
            FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
          );

      await expectLater(
        combinado.borrar(uid: uid, reporteId: id),
        throwsA(isA<FirebaseException>()),
      );
      expect(await local.existe(uid: uid, reporteId: id), isFalse);
    });

    test('subirCopiaLocal sube la foto antigua que solo está en el teléfono',
        () async {
      final bytes = jpeg();
      await local.guardar(
        uid: uid,
        reporteId: id,
        ruta: archivo('vieja.jpg', bytes),
      );
      expect(await nube.existe(uid: uid, reporteId: id), isFalse);

      expect(await combinado.subirCopiaLocal(uid: uid, reporteId: id), isTrue);

      expect(await nube.leer(uid: uid, reporteId: id), bytes);
    });

    test('subirCopiaLocal sin copia local devuelve false', () async {
      expect(await combinado.subirCopiaLocal(uid: uid, reporteId: id), isFalse);
      expect((await db.collection('fotos').get()).docs, isEmpty);
    });
  });
}
