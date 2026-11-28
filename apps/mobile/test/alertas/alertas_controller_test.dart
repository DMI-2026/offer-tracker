import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/alertas_controller.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepositorioFalso implements RepositorioAlertas {
  final List<AlertaGuardada> alertas = [];

  @override
  Future<List<AlertaGuardada>> listar(String uid) async =>
      alertas.where((a) => a.uid == uid).toList();

  @override
  Future<void> crear(AlertaGuardada alerta) async => alertas.add(alerta);

  @override
  Future<void> actualizar(AlertaGuardada alerta) async {
    final i = alertas.indexWhere((a) => a.id == alerta.id);
    if (i >= 0) alertas[i] = alerta;
  }

  @override
  Future<void> borrar(String id) async =>
      alertas.removeWhere((a) => a.id == id);
}

void main() {
  test('valida el término y el precio objetivo', () {
    expect(AlertasController.validar(termino: 'A', precio: '0'), isNotEmpty);
    expect(
      AlertasController.validar(termino: 'Audífonos', precio: '49900'),
      isEmpty,
    );
  });

  test('crea, edita, pausa y borra alertas del usuario', () async {
    final repo = _RepositorioFalso();
    final controller = AlertasController(repositorio: repo, uid: 'uid-1');
    addTearDown(controller.dispose);

    expect(
      await controller.crear(termino: 'Audífonos', objetivoCentavos: 42000),
      isTrue,
    );
    expect(controller.alertas, hasLength(1));
    final alerta = controller.alertas.single;

    expect(
      await controller.actualizar(
        alerta.copiarCon(objetivoCentavos: 40000, activa: false),
      ),
      isTrue,
    );
    expect(controller.alertas.single.objetivoCentavos, 40000);
    expect(controller.alertas.single.activa, isFalse);

    expect(await controller.borrar(alerta.id), isTrue);
    expect(controller.alertas, isEmpty);
  });
}
