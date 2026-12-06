import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/alertas_controller.dart';
import 'package:cazaofertas/alertas/alertas_page.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepositorioFalso implements RepositorioAlertas {
  _RepositorioFalso([List<AlertaGuardada> iniciales = const []])
      : alertas = List.of(iniciales);

  final List<AlertaGuardada> alertas;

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
  Future<_RepositorioFalso> montar(
    WidgetTester tester, [
    List<AlertaGuardada> iniciales = const [],
  ]) async {
    final repositorio = _RepositorioFalso(iniciales);
    final controller = AlertasController(repositorio: repositorio, uid: 'u1');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: AlertasPage(uid: 'u1', controller: controller)),
    );
    await tester.pumpAndSettle();
    return repositorio;
  }

  testWidgets('crear una alerta con precio en pesos y centavos', (
    tester,
  ) async {
    final repositorio = await montar(tester);

    await tester.tap(find.byKey(const Key('alerta-nueva')));
    await tester.pumpAndSettle();
    expect(find.text('Precio objetivo en pesos'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('alerta-termino')), 'Monitor');
    await tester.enterText(find.byKey(const Key('alerta-precio')), '2499.50');
    await tester.tap(find.byKey(const Key('alerta-guardar')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(repositorio.alertas.single.objetivoCentavos, 249950);
  });

  testWidgets('editar una alerta sin tocar el precio lo conserva', (
    tester,
  ) async {
    final repositorio = await montar(tester, const [
      AlertaGuardada(
        id: 'a1',
        uid: 'u1',
        termino: 'Audífonos',
        objetivoCentavos: 99900,
        activa: true,
        creado: '2026-12-05T10:00:00.000Z',
      ),
    ]);

    await tester.tap(find.byKey(const Key('alerta-editar-a1')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('alerta-precio')))
          .controller!
          .text,
      '999',
    );
    await tester.tap(find.byKey(const Key('alerta-guardar')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(repositorio.alertas.single.objetivoCentavos, 99900);
  });
}
