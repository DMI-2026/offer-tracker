import 'dart:typed_data';

import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/alertas_controller.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/favoritos/favoritos_controller.dart';
import 'package:cazaofertas/capacidades/servicio_foto.dart';
import 'package:cazaofertas/core/validacion_imagen.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/reportes/reportes_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../capacidades/fakes_capacidades.dart';
import '../reportes/fakes_reportes.dart';

class _AlertasEspia implements RepositorioAlertas {
  int llamadasCrear = 0;

  @override
  Future<List<AlertaGuardada>> listar(String uid) async => [];

  @override
  Future<void> crear(AlertaGuardada alerta) async => llamadasCrear++;

  @override
  Future<void> actualizar(AlertaGuardada alerta) async {}

  @override
  Future<void> borrar(String id) async {}
}

class _FotosInvalidas implements ServicioAlmacenamientoFotos {
  @override
  Future<void> guardar({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    throw const ImagenInvalidaException(
        'El archivo no es una imagen JPEG, PNG o WebP.');
  }

  @override
  Future<void> borrar({required String uid, required String reporteId}) async {}

  @override
  Future<bool> existe({required String uid, required String reporteId}) async =>
      false;

  @override
  Future<bool> subirCopiaLocal({
    required String uid,
    required String reporteId,
  }) async =>
      false;

  @override
  Future<Uint8List?> leer({
    required String uid,
    required String reporteId,
  }) async =>
      null;
}

void main() {
  test('reportes no llega al repositorio con datos inválidos', () async {
    final repo = RepositorioReportesFalso();
    final controller = ReportesController(
      repositorio: repo,
      fotos: AlmacenFotosFalso(),
      uid: 'uid-1',
    );
    addTearDown(controller.dispose);

    final ok = await controller.crear(
      producto: 'A',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
    );

    expect(ok, isFalse);
    expect(controller.error, contains('producto'));
    expect(repo.llamadasCrear, 0);
  });

  test(
      'D-17: una foto inválida no se sube; el reporte queda sin foto y se avisa',
      () async {
    final repo = RepositorioReportesFalso();
    final controller = ReportesController(
      repositorio: repo,
      fotos: _FotosInvalidas(),
      uid: 'uid-1',
    );
    addTearDown(controller.dispose);

    final ok = await controller.crear(
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: '',
      zona: 'Centro',
      foto: const FotoCapturada(ruta: 'falsa.jpg', nombre: 'falsa.jpg'),
    );

    expect(ok, isTrue);
    expect(controller.avisoFoto, ReportesController.mensajeFotoNoSubida);
    expect(repo.reportes.single.conFoto, isFalse);
  });

  test('favoritos valida aunque la vista se salte el formulario', () async {
    final repo = RepositorioFavoritosMemoria();
    final controller = FavoritosController(repositorio: repo, uid: 'uid-1');
    addTearDown(controller.dispose);

    final ok = await controller.guardar(
      producto: 'Audífonos',
      tienda: 'Amazon',
      precioCentavos: 0,
    );

    expect(ok, isFalse);
    expect(controller.error, contains('precio'));
  });

  test('alertas valida antes de crear', () async {
    final repo = _AlertasEspia();
    final controller = AlertasController(repositorio: repo, uid: 'uid-1');
    addTearDown(controller.dispose);

    final ok = await controller.crear(termino: 'A', objetivoCentavos: 100);

    expect(ok, isFalse);
    expect(controller.error, isNotNull);
    expect(repo.llamadasCrear, 0);
  });
}
