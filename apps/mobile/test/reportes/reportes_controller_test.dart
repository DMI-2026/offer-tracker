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
    'D-13: crear guarda la foto en el teléfono, no pone foto_url y recarga '
    'la lista',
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
      expect(controller.tieneFoto(creado), isTrue);
      expect(repositorio.reportes.single.aMapa(), isNot(contains('foto_url')));
    },
  );

  test('sin foto no se guarda nada en el teléfono', () async {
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

  test('si Firestore rechaza el reporte, la foto local no queda huérfana',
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
    expect(fotos.existentes, isEmpty);
  });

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
