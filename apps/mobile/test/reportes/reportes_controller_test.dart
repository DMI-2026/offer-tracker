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
      // #49: se guarda la ruta en Storage, nunca un enlace con token.
      final creado = controller.reportes.first;
      expect(creado.fotoUrl, 'fotos/uid-1/${creado.id}.jpg');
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

  group('#49 foto autenticada', () {
    const conEnlaceViejo = Reporte(
      id: 'r1',
      uid: uid,
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
      creado: '2026-11-27T10:00:00',
      fotoUrl:
          'https://firebasestorage.googleapis.com/v0/b/x/o/fotos%2Fuid-1%2Fr1.jpg?alt=media&token=abc',
    );

    test('editar un reporte con enlace viejo guarda la ruta en su lugar',
        () async {
      final repositorio = RepositorioReportesFalso(iniciales: [conEnlaceViejo]);
      final controller = ReportesController(
        repositorio: repositorio,
        fotos: AlmacenFotosFalso(),
        uid: uid,
      );
      addTearDown(controller.dispose);
      await controller.cargar();

      final ok = await controller.actualizar(
        reporte: conEnlaceViejo,
        producto: 'Audífonos',
        tienda: 'Tienda',
        precioCentavos: 45000,
        descripcion: '',
        zona: 'Centro',
      );

      expect(ok, isTrue);
      expect(repositorio.reportes.single.fotoUrl, 'fotos/uid-1/r1.jpg');
    });

    test('descargarFoto lee los bytes con la sesión del dueño', () async {
      final fotos = AlmacenFotosFalso();
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(iniciales: [conEnlaceViejo]),
        fotos: fotos,
        uid: uid,
      );
      addTearDown(controller.dispose);

      final bytes = await controller.descargarFoto(conEnlaceViejo);

      expect(bytes, fotos.bytes);
      expect(fotos.descargadas, ['uid-1/r1']);
    });

    test('si la descarga falla devuelve null sin romper la pantalla', () async {
      final fotos = AlmacenFotosFalso()..fallarDescarga = true;
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(iniciales: [conEnlaceViejo]),
        fotos: fotos,
        uid: uid,
      );
      addTearDown(controller.dispose);

      expect(await controller.descargarFoto(conEnlaceViejo), isNull);
    });
  });
}
