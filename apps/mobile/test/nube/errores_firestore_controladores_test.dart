import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/alertas_controller.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/favoritos/favorito_guardado.dart';
import 'package:cazaofertas/favoritos/favoritos_controller.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/nube/repositorio_ofertas_nube.dart';
import 'package:cazaofertas/reportes/reportes_controller.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../capacidades/fakes_capacidades.dart';
import '../reportes/fakes_reportes.dart';

/// #108: los repositorios de reportes, alertas y favoritos dejan pasar la
/// FirebaseException; los controladores deben leer `error.code` (como hace
/// FirestoreOfertasRepository) y no el texto de la excepción.
FirebaseException _fallo(String codigo) =>
    FirebaseException(plugin: 'cloud_firestore', code: codigo);

class _AlertasQueFallan implements RepositorioAlertas {
  _AlertasQueFallan(this.error);
  final Object error;

  @override
  Future<List<AlertaGuardada>> listar(String uid) async => throw error;
  @override
  Future<void> crear(AlertaGuardada alerta) async => throw error;
  @override
  Future<void> actualizar(AlertaGuardada alerta) async => throw error;
  @override
  Future<void> borrar(String id) async => throw error;
}

class _FavoritosQueFallan implements RepositorioFavoritos {
  _FavoritosQueFallan(this.error);
  final Object error;

  @override
  Future<List<FavoritoGuardado>> listar(String uid) async => throw error;
  @override
  Future<void> guardar(FavoritoGuardado favorito) async => throw error;
  @override
  Future<void> eliminar(String id) async => throw error;
}

void main() {
  test('nubeFailureDeError usa el código de FirebaseException', () {
    expect(nubeFailureDeError(_fallo('permission-denied')), isA<PermisoNube>());
    expect(nubeFailureDeError(_fallo('unavailable')), isA<ConexionNube>());
    expect(nubeFailureDeError(_fallo('internal')), isA<NubeDesconocida>());
    expect(nubeFailureDeError(const ConexionNube()), isA<ConexionNube>());
    expect(nubeFailureDeError(StateError('x')), isA<NubeDesconocida>());
  });

  test('reportes: permiso negado y sin conexión tienen su mensaje', () async {
    final sinPermiso = ReportesController(
      repositorio: RepositorioReportesFalso(
        errorAlCrear: _fallo('permission-denied'),
      ),
      fotos: AlmacenFotosFalso(),
      uid: 'uid-1',
    );
    addTearDown(sinPermiso.dispose);
    await sinPermiso.crear(
      producto: 'Café',
      tienda: 'Soriana',
      precioCentavos: 15900,
      descripcion: '',
      zona: 'Centro',
    );
    expect(sinPermiso.error, 'No tienes permiso para guardar este reporte.');

    final sinRed = ReportesController(
      repositorio:
          RepositorioReportesFalso(errorAlCrear: _fallo('unavailable')),
      fotos: AlmacenFotosFalso(),
      uid: 'uid-1',
    );
    addTearDown(sinRed.dispose);
    await sinRed.crear(
      producto: 'Café',
      tienda: 'Soriana',
      precioCentavos: 15900,
      descripcion: '',
      zona: 'Centro',
    );
    expect(sinRed.error, startsWith('Sin conexión'));
  });

  test('alertas: permiso negado y sin conexión tienen su mensaje', () async {
    final sinPermiso = AlertasController(
      repositorio: _AlertasQueFallan(_fallo('permission-denied')),
      uid: 'uid-1',
    );
    addTearDown(sinPermiso.dispose);
    await sinPermiso.borrar('uid-1_0');
    expect(sinPermiso.error, 'No tienes permiso para borrar esta alerta.');

    final sinRed = AlertasController(
      repositorio: _AlertasQueFallan(_fallo('unavailable')),
      uid: 'uid-1',
    );
    addTearDown(sinRed.dispose);
    await sinRed.cargar();
    expect(sinRed.error, startsWith('Sin conexión'));
  });

  test('favoritos: permiso negado y sin conexión tienen su mensaje', () async {
    final sinPermiso = FavoritosController(
      repositorio: _FavoritosQueFallan(_fallo('permission-denied')),
      uid: 'uid-1',
    );
    addTearDown(sinPermiso.dispose);
    await sinPermiso.guardar(
      producto: 'Audífonos',
      tienda: 'Amazon',
      precioCentavos: 45000,
    );
    expect(sinPermiso.error, 'No tienes permiso para guardar este favorito.');

    final sinRed = FavoritosController(
      repositorio: _FavoritosQueFallan(_fallo('deadline-exceeded')),
      uid: 'uid-1',
    );
    addTearDown(sinRed.dispose);
    await sinRed.cargar();
    expect(sinRed.error, startsWith('Sin conexión'));
  });
}
