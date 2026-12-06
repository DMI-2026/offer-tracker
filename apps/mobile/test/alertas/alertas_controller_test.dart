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

  group('reglas de Firestore: ranuras y correo verificado', () {
    test('usa la primera ranura libre {uid}_n y reutiliza las borradas',
        () async {
      final repo = _RepositorioFalso();
      final controller = AlertasController(repositorio: repo, uid: 'uid-1');
      addTearDown(controller.dispose);

      await controller.crear(termino: 'Audífonos', objetivoCentavos: 42000);
      await controller.crear(termino: 'Monitor', objetivoCentavos: 300000);
      expect(repo.alertas.map((a) => a.id), ['uid-1_0', 'uid-1_1']);

      await controller.borrar('uid-1_0');
      await controller.crear(termino: 'Teclado', objetivoCentavos: 90000);
      expect(
          repo.alertas.map((a) => a.id), containsAll(['uid-1_0', 'uid-1_1']));
    });

    test('con 50 alertas no intenta crear otra y lo explica', () async {
      final repo = _RepositorioFalso();
      for (var n = 0; n < 50; n++) {
        repo.alertas.add(
          AlertaGuardada(
            id: 'uid-1_$n',
            uid: 'uid-1',
            termino: 'Producto $n',
            objetivoCentavos: 1000,
            activa: true,
            creado: '2026-12-05T10:00:00.000',
          ),
        );
      }
      final controller = AlertasController(repositorio: repo, uid: 'uid-1');
      addTearDown(controller.dispose);

      final ok =
          await controller.crear(termino: 'Otro', objetivoCentavos: 1000);

      expect(ok, isFalse);
      expect(repo.alertas, hasLength(50));
      expect(controller.error, contains('máximo de 50 alertas'));
    });

    test('sin correo verificado no crea ni edita, y explica cómo verificar',
        () async {
      final repo = _RepositorioFalso();
      final controller = AlertasController(
        repositorio: repo,
        uid: 'uid-1',
        correoVerificado: false,
      );
      addTearDown(controller.dispose);

      expect(
        await controller.crear(termino: 'Audífonos', objetivoCentavos: 42000),
        isFalse,
      );
      expect(repo.alertas, isEmpty);
      expect(controller.error, startsWith('Verifica tu correo'));

      controller.correoVerificado = true;
      expect(
        await controller.crear(termino: 'Audífonos', objetivoCentavos: 42000),
        isTrue,
      );
      controller.correoVerificado = false;
      expect(
        await controller.actualizar(
          controller.alertas.single.copiarCon(activa: false),
        ),
        isFalse,
      );
      expect(repo.alertas.single.activa, isTrue);
    });
  });
}
