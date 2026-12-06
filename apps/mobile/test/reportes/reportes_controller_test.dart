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

  test(
    'crear sube la foto reducida, guarda la zona y recarga la lista',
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
      expect(controller.reportes.first.uid, uid);
      expect(controller.reportes.first.fotoUrl, contains('https://storage'));
      expect(fotos.subidas, hasLength(1));
      expect(controller.reportes.first.latitud, 19.7);
    },
  );

  test('permission-denied se traduce a un mensaje de permiso', () async {
    final controller = ReportesController(
      repositorio: RepositorioReportesFalso(errorAlCrear: const PermisoNube()),
      fotos: AlmacenFotosFalso(),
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

    expect(ok, isFalse);
    expect(controller.error, contains('No tienes permiso'));
    expect(controller.reportes, isEmpty);
  });

  test('borrar quita el reporte y su foto de la nube', () async {
    const reporte = Reporte(
      id: 'r1',
      uid: uid,
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
      creado: '2026-11-27T10:00:00',
      fotoUrl: 'https://storage.example/uid-1/r1.jpg',
    );
    final repositorio = RepositorioReportesFalso(iniciales: [reporte]);
    final fotos = AlmacenFotosFalso();
    final controller = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: uid,
    );
    addTearDown(controller.dispose);
    await controller.cargar();

    final ok = await controller.borrar(reporte);

    expect(ok, isTrue);
    expect(repositorio.llamadasBorrar, 1);
    expect(fotos.borradas, ['uid-1/r1']);
    expect(controller.reportes, isEmpty);
  });
}
