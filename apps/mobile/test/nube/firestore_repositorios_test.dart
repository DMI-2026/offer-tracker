import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/favoritos/favorito_guardado.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/nube/firestore_ofertas_repository.dart';
import 'package:cazaofertas/nube/oferta_nube.dart';
import 'package:cazaofertas/nube/repositorio_ofertas_nube.dart';
import 'package:cazaofertas/reportes/reporte.dart';
import 'package:cazaofertas/reportes/repositorio_reportes.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

/// #52: los repositorios de Firestore contra un Firestore en memoria
/// (fake_cloud_firestore). Se revisa el documento que queda guardado, el
/// filtro por dueño, el orden y que un documento mal formado no rompa la lista.

FirebaseException _fallo(String codigo) =>
    FirebaseException(plugin: 'cloud_firestore', code: codigo);

/// Firestore cuya colección falla con [codigo] al agregar o consultar.
/// fake_cloud_firestore solo permite inyectar errores en documentos, no en
/// `add` ni en consultas, que son las llamadas de FirestoreOfertasRepository.
class _FirestoreQueFalla implements FirebaseFirestore {
  _FirestoreQueFalla(this.codigo);

  final String codigo;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _ColeccionQueFalla(codigo);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class (doble de prueba; Query es @sealed)
class _ColeccionQueFalla implements CollectionReference<Map<String, dynamic>> {
  _ColeccionQueFalla(this.codigo);

  final String codigo;

  @override
  Future<DocumentReference<Map<String, dynamic>>> add(
          Map<String, dynamic> data) =>
      Future.error(_fallo(codigo));

  @override
  Query<Map<String, dynamic>> orderBy(Object field,
          {bool descending = false}) =>
      this;

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      Future.error(_fallo(codigo));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Reporte _reporte(String id,
        {String uid = 'uid-1', String creado = '2026-12-01T10:00:00Z'}) =>
    Reporte(
      id: id,
      uid: uid,
      producto: 'Leche $id',
      tienda: 'Soriana',
      precioCentavos: 2990,
      descripcion: 'Precio en anaquel',
      zona: 'Centro',
      creado: creado,
      latitud: 18.92,
      longitud: -99.23,
    );

AlertaGuardada _alerta(String id,
        {String uid = 'uid-1', String creado = '2026-12-01T10:00:00Z'}) =>
    AlertaGuardada(
      id: id,
      uid: uid,
      termino: 'Audífonos $id',
      objetivoCentavos: 49900,
      activa: true,
      creado: creado,
    );

FavoritoGuardado _favorito(String id,
        {String uid = 'uid-1', String creado = '2026-12-01T10:00:00Z'}) =>
    FavoritoGuardado(
      id: id,
      uid: uid,
      producto: 'Teclado $id',
      tienda: 'Amazon',
      precioCentavos: 79900,
      moneda: 'MXN',
      creado: creado,
    );

void main() {
  late FakeFirebaseFirestore db;

  setUp(() => db = FakeFirebaseFirestore());

  group('FirestoreOfertasRepository', () {
    test('lista ordenado por producto e ignora documentos mal formados',
        () async {
      final ofertas = db.collection('ofertas');
      await ofertas.doc('b').set(const OfertaNube(
            id: 'b',
            producto: 'Teclado',
            tienda: 'Amazon',
            precioCentavos: 79900,
            moneda: 'MXN',
            activa: true,
          ).aMapa());
      await ofertas.doc('a').set(const OfertaNube(
            id: 'a',
            producto: 'Audífonos',
            tienda: 'Liverpool',
            precioCentavos: 49900,
            moneda: 'MXN',
            activa: false,
          ).aMapa());
      await ofertas
          .doc('rota')
          .set({'producto': 'Mouse', 'precio_centavos': 'caro'});

      final lista = await FirestoreOfertasRepository(firestore: db).listar();

      expect(lista.map((o) => (o.id, o.producto, o.precioCentavos, o.activa)), [
        ('a', 'Audífonos', 49900, false),
        ('b', 'Teclado', 79900, true),
      ]);
    });

    test('crear guarda el mapa de la oferta y la devuelve con el id generado',
        () async {
      final creada = await FirestoreOfertasRepository(firestore: db).crear(
        const OfertaNube(
          id: '',
          producto: 'Monitor',
          tienda: 'Cyberpuerta',
          precioCentavos: 299900,
          moneda: 'MXN',
          activa: true,
        ),
      );

      expect(creada.id, isNotEmpty);
      expect(creada.producto, 'Monitor');
      final guardado = await db.collection('ofertas').doc(creada.id).get();
      expect(guardado.data(), {
        'producto': 'Monitor',
        'tienda': 'Cyberpuerta',
        'precio_centavos': 299900,
        'moneda': 'MXN',
        'activa': true,
      });
    });

    test('permission-denied se convierte en PermisoNube', () async {
      await expectLater(
        FirestoreOfertasRepository(
                firestore: _FirestoreQueFalla('permission-denied'))
            .crear(const OfertaNube(
          id: '',
          producto: 'Monitor',
          tienda: 'Cyberpuerta',
          precioCentavos: 299900,
          moneda: 'MXN',
          activa: true,
        )),
        throwsA(isA<PermisoNube>()),
      );
    });

    test('unavailable al listar se convierte en ConexionNube', () async {
      await expectLater(
        FirestoreOfertasRepository(firestore: _FirestoreQueFalla('unavailable'))
            .listar(),
        throwsA(isA<ConexionNube>()),
      );
    });

    test('#108 esEditor: solo con editores/{uid} y activo == true', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('editores').doc('editor').set({'activo': true});
      await db.collection('editores').doc('pausado').set({'activo': false});
      final repo = FirestoreOfertasRepository(firestore: db);

      expect(await repo.esEditor('editor'), isTrue);
      expect(await repo.esEditor('pausado'), isFalse);
      expect(await repo.esEditor('otro'), isFalse);
    });

    test('#108 esEditor: si Firestore falla, no se ofrece el formulario',
        () async {
      final db = FakeFirebaseFirestore();
      whenCalling(Invocation.method(#get, null))
          .on(db.collection('editores').doc('uid-1'))
          .thenThrow(_fallo('permission-denied'));

      expect(
        await FirestoreOfertasRepository(firestore: db).esEditor('uid-1'),
        isFalse,
      );
    });
  });

  group('FirestoreReportesRepository', () {
    test('crear guarda el documento con el id del reporte y sin foto_url',
        () async {
      await FirestoreReportesRepository(firestore: db).crear(_reporte('r1'));

      final guardado = await db.collection('reportes').doc('r1').get();
      expect(guardado.data(), {
        'uid': 'uid-1',
        'producto': 'Leche r1',
        'tienda': 'Soriana',
        'precio_centavos': 2990,
        'descripcion': 'Precio en anaquel',
        'zona': 'Centro',
        'latitud': 18.92,
        'longitud': -99.23,
        'creado': '2026-12-01T10:00:00Z',
        'con_foto': false,
      });
    });

    test('D-17: con_foto viaja al documento y se lee de vuelta', () async {
      final repositorio = FirestoreReportesRepository(firestore: db);
      await repositorio.crear(_reporte('r1').copiarCon(conFoto: true));

      final guardado = await db.collection('reportes').doc('r1').get();
      expect(guardado.data()!['con_foto'], isTrue);
      expect((await repositorio.listar('uid-1')).single.conFoto, isTrue);
    });

    test('D-17: un reporte sin con_foto (anterior) se lee como sin foto',
        () async {
      await db.collection('reportes').doc('viejo').set({
        'uid': 'uid-1',
        'producto': 'Leche',
        'tienda': 'Soriana',
        'precio_centavos': 2990,
        'descripcion': '',
        'zona': 'Centro',
        'creado': '2026-12-01T10:00:00Z',
      });

      final lista =
          await FirestoreReportesRepository(firestore: db).listar('uid-1');

      expect(lista.single.conFoto, isFalse);
    });

    test(
        'lista solo los del dueño, del más nuevo al más viejo, sin los mal formados',
        () async {
      final repositorio = FirestoreReportesRepository(firestore: db);
      await repositorio
          .crear(_reporte('viejo', creado: '2026-11-01T10:00:00Z'));
      await repositorio
          .crear(_reporte('nuevo', creado: '2026-12-02T10:00:00Z'));
      await repositorio.crear(_reporte('ajeno', uid: 'uid-2'));
      await db
          .collection('reportes')
          .doc('roto')
          .set({'uid': 'uid-1', 'producto': 5});

      final lista = await repositorio.listar('uid-1');

      expect(lista.map((r) => r.id), ['nuevo', 'viejo']);
      expect(() => (lista).add(_reporte('x')), throwsUnsupportedError);
    });

    test('actualizar reemplaza los campos y borrar elimina el documento',
        () async {
      final repositorio = FirestoreReportesRepository(firestore: db);
      await repositorio.crear(_reporte('r1'));

      const editado = Reporte(
        id: 'r1',
        uid: 'uid-1',
        producto: 'Leche deslactosada',
        tienda: 'Soriana',
        precioCentavos: 3190,
        descripcion: '',
        zona: 'Norte',
        creado: '2026-12-01T10:00:00Z',
      );
      await repositorio.actualizar(editado);
      final tras = (await db.collection('reportes').doc('r1').get()).data()!;
      expect(tras['producto'], 'Leche deslactosada');
      expect(tras['precio_centavos'], 3190);
      expect(tras['latitud'], isNull);
      expect(tras.containsKey('foto_url'), isFalse);

      await repositorio.borrar('r1');
      expect((await db.collection('reportes').doc('r1').get()).exists, isFalse);
    });

    test(
        'D-13: actualizar un reporte viejo quita su foto_url y leerlo no '
        'se rompe', () async {
      await db.collection('reportes').doc('viejo').set({
        ..._reporte('viejo').aMapa(),
        'foto_url': '',
      });
      final repositorio = FirestoreReportesRepository(firestore: db);

      final leido = (await repositorio.listar('uid-1')).single;
      expect(leido.producto, 'Leche viejo');

      await repositorio.actualizar(leido.copiarCon(precioCentavos: 3190));
      final tras = (await db.collection('reportes').doc('viejo').get()).data()!;
      expect(tras['precio_centavos'], 3190);
      expect(tras.containsKey('foto_url'), isFalse);
    });

    test('actualizar un reporte que ya no existe falla en lugar de crearlo',
        () async {
      await expectLater(
        FirestoreReportesRepository(firestore: db)
            .actualizar(_reporte('fantasma')),
        throwsA(isA<FirebaseException>()),
      );
      expect((await db.collection('reportes').doc('fantasma').get()).exists,
          isFalse);
    });

    test(
        'un rechazo de las reglas al crear llega al controlador sin guardar nada',
        () async {
      whenCalling(Invocation.method(#set, null))
          .on(db.collection('reportes').doc('r1'))
          .thenThrow(_fallo('permission-denied'));

      await expectLater(
        FirestoreReportesRepository(firestore: db).crear(_reporte('r1')),
        throwsA(isA<FirebaseException>()
            .having((e) => e.code, 'code', 'permission-denied')),
      );
    });
  });

  group('FirestoreAlertasRepository', () {
    test('crear guarda exactamente los campos de la alerta', () async {
      await FirestoreAlertasRepository(firestore: db).crear(_alerta('a1'));

      final guardado = await db.collection('alertas').doc('a1').get();
      expect(guardado.data(), {
        'uid': 'uid-1',
        'termino': 'Audífonos a1',
        'objetivo_centavos': 49900,
        'activa': true,
        'creado': '2026-12-01T10:00:00Z',
      });
    });

    test('lista solo las del dueño, ordenadas y sin las mal formadas',
        () async {
      final repositorio = FirestoreAlertasRepository(firestore: db);
      await repositorio.crear(_alerta('vieja', creado: '2026-11-01T10:00:00Z'));
      await repositorio.crear(_alerta('nueva', creado: '2026-12-02T10:00:00Z'));
      await repositorio.crear(_alerta('ajena', uid: 'uid-2'));
      await db
          .collection('alertas')
          .doc('rota')
          .set({'uid': 'uid-1', 'activa': 'sí'});

      final lista = await repositorio.listar('uid-1');

      expect(lista.map((a) => a.id), ['nueva', 'vieja']);
    });

    test('actualizar pausa la alerta y borrar la elimina', () async {
      final repositorio = FirestoreAlertasRepository(firestore: db);
      await repositorio.crear(_alerta('a1'));

      await repositorio.actualizar(const AlertaGuardada(
        id: 'a1',
        uid: 'uid-1',
        termino: 'Audífonos a1',
        objetivoCentavos: 45000,
        activa: false,
        creado: '2026-12-01T10:00:00Z',
      ));
      final tras = (await db.collection('alertas').doc('a1').get()).data()!;
      expect((tras['activa'], tras['objetivo_centavos']), (false, 45000));

      await repositorio.borrar('a1');
      expect(await repositorio.listar('uid-1'), isEmpty);
    });

    test('actualizar una alerta que ya no existe falla', () async {
      await expectLater(
        FirestoreAlertasRepository(firestore: db)
            .actualizar(_alerta('fantasma')),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  group('FirestoreFavoritosRepository', () {
    test('guardar crea el documento y guardar otra vez lo reemplaza', () async {
      final repositorio = FirestoreFavoritosRepository(firestore: db);
      await repositorio.guardar(_favorito('f1'));
      await repositorio.guardar(const FavoritoGuardado(
        id: 'f1',
        uid: 'uid-1',
        producto: 'Teclado f1',
        tienda: 'Amazon',
        precioCentavos: 69900,
        moneda: 'MXN',
        creado: '2026-12-01T10:00:00Z',
      ));

      final guardados = await db.collection('favoritos').get();
      expect(guardados.docs.map((d) => d.id), ['f1']);
      expect(guardados.docs.single.data(), {
        'uid': 'uid-1',
        'producto': 'Teclado f1',
        'tienda': 'Amazon',
        'precio_centavos': 69900,
        'moneda': 'MXN',
        'creado': '2026-12-01T10:00:00Z',
      });
    });

    test('lista solo los del dueño, ordenados y sin los mal formados',
        () async {
      final repositorio = FirestoreFavoritosRepository(firestore: db);
      await repositorio
          .guardar(_favorito('viejo', creado: '2026-11-01T10:00:00Z'));
      await repositorio
          .guardar(_favorito('nuevo', creado: '2026-12-02T10:00:00Z'));
      await repositorio.guardar(_favorito('ajeno', uid: 'uid-2'));
      await db
          .collection('favoritos')
          .doc('roto')
          .set({'uid': 'uid-1', 'producto': 5});

      expect((await repositorio.listar('uid-1')).map((f) => f.id),
          ['nuevo', 'viejo']);
    });

    test('eliminar quita el favorito; un fallo de Firestore se propaga',
        () async {
      final repositorio = FirestoreFavoritosRepository(firestore: db);
      await repositorio.guardar(_favorito('f1'));
      await repositorio.eliminar('f1');
      expect(
          (await db.collection('favoritos').doc('f1').get()).exists, isFalse);

      whenCalling(Invocation.method(#delete, null))
          .on(db.collection('favoritos').doc('f2'))
          .thenThrow(_fallo('permission-denied'));
      await expectLater(
          repositorio.eliminar('f2'), throwsA(isA<FirebaseException>()));
    });
  });
}
