import 'package:cazaofertas/capacidades/servicio_foto.dart';
import 'package:cazaofertas/capacidades/servicio_ubicacion.dart';
import 'package:cazaofertas/core/validacion.dart';
import 'package:cazaofertas/nube/repositorio_ofertas_nube.dart';
import 'package:cazaofertas/reportes/reporte.dart';
import 'package:cazaofertas/reportes/reportes_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../capacidades/fakes_capacidades.dart';
import 'fakes_reportes.dart';

void main() {
  const uid = 'uid-1';

  test('valida producto, tienda y precio antes de tocar la nube', () {
    expect(
      ReportesController.validar(producto: 'A', tienda: '', precio: '0'),
      contains('producto'),
    );
    expect(
      ReportesController.validar(
        producto: 'Audífonos',
        tienda: '',
        precio: '1',
      ),
      contains('tienda'),
    );
    expect(
      ReportesController.validar(
        producto: 'Audífonos',
        tienda: 'Tienda',
        precio: '-5',
      ),
      Validadores.mensajePrecioTexto,
    );
    expect(
      ReportesController.validar(
        producto: 'Audífonos',
        tienda: 'Tienda',
        precio: '49900',
      ),
      isEmpty,
    );
  });

  const reporteR1 = Reporte(
    id: 'r1',
    uid: uid,
    producto: 'Audífonos',
    tienda: 'Tienda',
    precioCentavos: 49900,
    descripcion: '',
    zona: 'Centro',
    creado: '2026-11-27T10:00:00',
  );

  test(
    'D-17: crear con foto crea el reporte con con_foto, sube la foto a la '
    'nube y recarga la lista',
    () async {
      final repositorio = RepositorioReportesFalso();
      final fotos = AlmacenFotosFalso();
      final controller = ReportesController(
        repositorio: repositorio,
        fotos: fotos,
        uid: uid,
      );
      addTearDown(controller.dispose);

      final ok = await controller.crear(
        producto: 'Audífonos',
        tienda: 'Tienda',
        precioCentavos: 49900,
        descripcion: 'Con cancelación',
        zona: 'Centro',
        foto: FotoFalsa.foto,
        posicion: const PosicionAproximada(latitud: 19.7, longitud: -101.2),
      );

      expect(ok, isTrue);
      expect(controller.reportes, hasLength(1));
      final creado = controller.reportes.single;
      expect(creado.uid, uid);
      expect(creado.latitud, 19.7);
      expect(fotos.guardadas, ['uid-1/${creado.id}']);
      expect(creado.conFoto, isTrue);
      expect(controller.tieneFoto(creado), isTrue);
      expect(controller.avisoFoto, isNull);
      final mapa = repositorio.reportes.single.aMapa();
      expect(mapa['con_foto'], isTrue);
      expect(mapa, isNot(contains('foto_url')));
    },
  );

  test(
    'D-17: si la foto no se sube el reporte se conserva sin foto y se avisa',
    () async {
      final repositorio = RepositorioReportesFalso();
      final fotos = AlmacenFotosFalso()..fallarGuardado = true;
      final controller = ReportesController(
        repositorio: repositorio,
        fotos: fotos,
        uid: uid,
      );
      addTearDown(controller.dispose);

      final ok = await controller.crear(
        producto: 'Audífonos',
        tienda: 'Tienda',
        precioCentavos: 49900,
        descripcion: '',
        zona: 'Centro',
        foto: FotoFalsa.foto,
      );

      expect(ok, isTrue);
      expect(controller.error, isNull);
      expect(
        controller.avisoFoto,
        'Guardamos el reporte, pero la foto no se pudo subir. Puedes '
        'editarlo y volver a intentarlo',
      );
      final guardado = repositorio.reportes.single;
      expect(guardado.conFoto, isFalse);
      expect(guardado.aMapa()['con_foto'], isFalse);
      expect(controller.tieneFoto(controller.reportes.single), isFalse);
      expect(fotos.existentes, isEmpty);
    },
  );

  test('D-17: sin foto el reporte se crea con con_foto en false', () async {
    final repositorio = RepositorioReportesFalso();
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: AlmacenFotosFalso(),
      uid: uid,
    );
    addTearDown(controller.dispose);

    await controller.crear(
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
    );

    expect(repositorio.reportes.single.aMapa()['con_foto'], isFalse);
  });

  test('sin foto no se sube nada', () async {
    final fotos = AlmacenFotosFalso();
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(),
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);

    final ok = await controller.crear(
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
    );

    expect(ok, isTrue);
    expect(fotos.guardadas, isEmpty);
    expect(controller.tieneFoto(controller.reportes.single), isFalse);
  });

  test('si Firestore rechaza el reporte, no se sube la foto (sin huérfanos)',
      () async {
    final fotos = AlmacenFotosFalso();
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(errorAlCrear: const PermisoNube()),
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);

    final ok = await controller.crear(
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
      foto: FotoFalsa.foto,
    );

    expect(ok, isFalse);
    expect(controller.error, contains('No tienes permiso'));
    expect(controller.reportes, isEmpty);
    expect(fotos.guardadas, isEmpty);
    expect(fotos.existentes, isEmpty);
  });

  test('D-17: borrar quita el reporte y la foto de la nube', () async {
    final conFoto = reporteR1.copiarCon(conFoto: true);
    final repositorio = RepositorioReportesFalso(iniciales: [conFoto]);
    final fotos = AlmacenFotosFalso()..existentes.add('uid-1/r1');
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await controller.borrar(conFoto);

    expect(ok, isTrue);
    expect(fotos.borradas, ['uid-1/r1']);
    expect(fotos.existentes, isEmpty);
    expect(controller.reportes, isEmpty);
  });

  test('D-17: un reporte sin foto no toca la nube al borrarse', () async {
    final repositorio = RepositorioReportesFalso(iniciales: [reporteR1]);
    final fotos = AlmacenFotosFalso();
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    expect(await controller.borrar(reporteR1), isTrue);
    expect(fotos.borradas, isEmpty);
  });

  test('D-17: si la foto no se puede borrar, el reporte igual se borra',
      () async {
    final conFoto = reporteR1.copiarCon(conFoto: true);
    final repositorio = RepositorioReportesFalso(iniciales: [conFoto]);
    final fotos = AlmacenFotosFalso()
      ..existentes.add('uid-1/r1')
      ..fallarBorrado = true;
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    expect(await controller.borrar(conFoto), isTrue);
    expect(controller.error, isNull);
    expect(controller.reportes, isEmpty);
  });

  Future<bool> editar(
    ReportesController controller,
    Reporte reporte, {
    FotoCapturada? foto,
    bool quitarFoto = false,
    bool subirFotoLocal = false,
  }) =>
      controller.actualizar(
        reporte: reporte,
        producto: 'Audífonos',
        tienda: 'Tienda',
        precioCentavos: 49900,
        descripcion: '',
        zona: 'Centro',
        foto: foto,
        quitarFoto: quitarFoto,
        subirFotoLocal: subirFotoLocal,
      );

  test('D-17: editar con foto nueva la sube y marca con_foto', () async {
    final repositorio = RepositorioReportesFalso(iniciales: [reporteR1]);
    final fotos = AlmacenFotosFalso();
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await editar(controller, reporteR1, foto: FotoFalsa.foto);

    expect(ok, isTrue);
    expect(fotos.guardadas, ['uid-1/r1']);
    expect(repositorio.reportes.single.conFoto, isTrue);
  });

  test('D-17: editar con foto nueva sobre una existente la reemplaza',
      () async {
    final conFoto = reporteR1.copiarCon(conFoto: true);
    final repositorio = RepositorioReportesFalso(iniciales: [conFoto]);
    final fotos = AlmacenFotosFalso()..existentes.add('uid-1/r1');
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    await editar(controller, conFoto, foto: FotoFalsa.foto);

    expect(fotos.guardadas, ['uid-1/r1']);
    expect(repositorio.reportes.single.conFoto, isTrue);
  });

  test('D-17: si la foto nueva falla al editar, no se cambia el reporte',
      () async {
    final repositorio = RepositorioReportesFalso(iniciales: [reporteR1]);
    final fotos = AlmacenFotosFalso()..fallarGuardado = true;
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await controller.actualizar(
      reporte: reporteR1,
      producto: 'Audífonos',
      tienda: 'Otra',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
      foto: FotoFalsa.foto,
    );

    expect(ok, isFalse);
    expect(controller.error, isNotNull);
    expect(repositorio.reportes.single.tienda, 'Tienda');
    expect(repositorio.reportes.single.conFoto, isFalse);
  });

  test('D-17: quitar la foto borra el documento y deja con_foto en false',
      () async {
    final conFoto = reporteR1.copiarCon(conFoto: true);
    final repositorio = RepositorioReportesFalso(iniciales: [conFoto]);
    final fotos = AlmacenFotosFalso()..existentes.add('uid-1/r1');
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await editar(controller, conFoto, quitarFoto: true);

    expect(ok, isTrue);
    expect(fotos.borradas, ['uid-1/r1']);
    expect(repositorio.reportes.single.conFoto, isFalse);
    expect(controller.tieneFoto(controller.reportes.single), isFalse);
  });

  test('D-17: editar sin tocar la foto conserva con_foto', () async {
    final conFoto = reporteR1.copiarCon(conFoto: true);
    final repositorio = RepositorioReportesFalso(iniciales: [conFoto]);
    final fotos = AlmacenFotosFalso()..existentes.add('uid-1/r1');
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    await editar(controller, conFoto);

    expect(repositorio.reportes.single.conFoto, isTrue);
    expect(fotos.guardadas, isEmpty);
    expect(fotos.borradas, isEmpty);
  });

  test(
    'D-17: un reporte antiguo con foto solo local se ofrece y se sube solo '
    'al pedirlo al editar',
    () async {
      final repositorio = RepositorioReportesFalso(iniciales: [reporteR1]);
      final fotos = AlmacenFotosFalso()..existentes.add('uid-1/r1');
      final controller = ReportesController(
        repositorio: repositorio,
        fotos: fotos,
        uid: uid,
      );
      addTearDown(controller.dispose);
      await controller.cargar();

      expect(controller.tieneFoto(reporteR1), isTrue);
      expect(controller.fotoSoloLocal(reporteR1), isTrue);
      // No se migra sola: cargar no sube nada.
      expect(fotos.subidasLocales, isEmpty);
      expect(repositorio.reportes.single.conFoto, isFalse);

      final ok = await editar(controller, reporteR1, subirFotoLocal: true);

      expect(ok, isTrue);
      expect(fotos.subidasLocales, ['uid-1/r1']);
      expect(repositorio.reportes.single.conFoto, isTrue);
      expect(controller.fotoSoloLocal(controller.reportes.single), isFalse);
    },
  );

  test('borrar quita el reporte de la nube y su foto del teléfono', () async {
    final repositorio = RepositorioReportesFalso(iniciales: [reporteR1]);
    final fotos = AlmacenFotosFalso()..existentes.add('uid-1/r1');
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await controller.borrar(reporteR1);

    expect(ok, isTrue);
    expect(repositorio.llamadasBorrar, 1);
    expect(fotos.borradas, ['uid-1/r1']);
    expect(fotos.existentes, isEmpty);
    expect(controller.reportes, isEmpty);
  });

  test('tieneFoto solo es verdadero si la foto está en este teléfono',
      () async {
    const r2 = Reporte(
      id: 'r2',
      uid: uid,
      producto: 'Café',
      tienda: 'Soriana',
      precioCentavos: 15900,
      descripcion: '',
      zona: 'Centro',
      creado: '2026-11-28T10:00:00',
    );
    // r2 tiene foto, pero de otra cuenta en este mismo teléfono.
    final fotos = AlmacenFotosFalso()
      ..existentes.addAll(['uid-1/r1', 'uid-2/r2']);
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(iniciales: [reporteR1, r2]),
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    expect(controller.tieneFoto(reporteR1), isTrue);
    expect(controller.tieneFoto(r2), isFalse);
  });

  test('leerFoto devuelve los bytes locales y null si falla', () async {
    final fotos = AlmacenFotosFalso()..existentes.add('uid-1/r1');
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(iniciales: [reporteR1]),
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);

    expect(await controller.leerFoto(reporteR1), fotos.bytes);
    fotos.fallarLectura = true;
    expect(await controller.leerFoto(reporteR1), isNull);
  });

  test('D-13: editar un reporte no vuelve a escribir foto_url', () async {
    final viejo = Reporte.desdeMapa('r1', {
      'uid': uid,
      'producto': 'Audífonos',
      'tienda': 'Tienda',
      'precio_centavos': 49900,
      'descripcion': '',
      'zona': 'Centro',
      'creado': '2026-11-27T10:00:00',
      'foto_url': '',
    });
    final repositorio = RepositorioReportesFalso(iniciales: [viejo]);
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: AlmacenFotosFalso(),
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await controller.actualizar(
      reporte: viejo,
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 45000,
      descripcion: '',
      zona: 'Centro',
    );

    expect(ok, isTrue);
    expect(repositorio.reportes.single.precioCentavos, 45000);
    expect(repositorio.reportes.single.aMapa(), isNot(contains('foto_url')));
  });

  test('#39: al llegar a 100 reportes se bloquea el alta con un mensaje',
      () async {
    final llenos = [
      for (var i = 0; i < 100; i++)
        Reporte(
          id: 'uid-1_$i',
          uid: uid,
          producto: 'Audífonos $i',
          tienda: 'Tienda',
          precioCentavos: 49900,
          descripcion: '',
          zona: 'Centro',
          creado: '2026-11-27T10:00:00.000Z',
        ),
    ];
    final repositorio = RepositorioReportesFalso(iniciales: llenos);
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: AlmacenFotosFalso(),
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await controller.crear(
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
    );

    expect(ok, isFalse);
    expect(controller.error, contains('límite'));
    expect(repositorio.llamadasCrear, 0);
  });

  test('#39: usa la primera ranura libre como id', () async {
    final previos = [
      const Reporte(
        id: 'uid-1_0',
        uid: uid,
        producto: 'Audífonos',
        tienda: 'Tienda',
        precioCentavos: 49900,
        descripcion: '',
        zona: 'Centro',
        creado: '2026-11-27T10:00:00.000Z',
      ),
    ];
    final repositorio = RepositorioReportesFalso(iniciales: previos);
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: AlmacenFotosFalso(),
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await controller.crear(
      producto: 'Teclado',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
    );

    expect(ok, isTrue);
    expect(repositorio.reportes.last.id, 'uid-1_1');
  });
}
