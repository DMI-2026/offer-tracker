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

  const activa = AlertaGuardada(
    id: 'a1',
    uid: 'u1',
    termino: 'Audífonos',
    objetivoCentavos: 99900,
    activa: true,
    creado: '2026-12-05T10:00:00.000Z',
  );

  testWidgets('#108 una alerta activa se dice en singular', (tester) async {
    await montar(tester, const [activa]);

    expect(find.text('1 alerta activa'), findsOneWidget);
    expect(find.text('1 alertas activas'), findsNothing);
  });

  group('#108 correo sin verificar', () {
    Future<(int, int)> montarSinVerificar(WidgetTester tester) async {
      var reenvios = 0;
      var comprobaciones = 0;
      final controller = AlertasController(
        repositorio: _RepositorioFalso(),
        uid: 'u1',
        correoVerificado: false,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: AlertasPage(
            uid: 'u1',
            controller: controller,
            correoVerificado: false,
            correo: 'usuario@example.com',
            onReenviarVerificacion: () async {
              reenvios++;
              return 'Te enviamos un nuevo enlace.';
            },
            onComprobarVerificacion: () async {
              comprobaciones++;
              return 'Todavía no vemos tu correo verificado.';
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('verificacion-reenviar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('verificacion-comprobar')));
      await tester.pumpAndSettle();
      return (reenvios, comprobaciones);
    }

    testWidgets('explica por qué y desactiva el botón +', (tester) async {
      final (reenvios, comprobaciones) = await montarSinVerificar(tester);

      expect(find.byKey(const Key('aviso-verificar-correo')), findsOneWidget);
      expect(find.textContaining('crear ni editar alertas'), findsOneWidget);
      final boton = tester.widget<FloatingActionButton>(
        find.byKey(const Key('alerta-nueva')),
      );
      expect(boton.onPressed, isNull);
      expect(boton.tooltip, 'Verifica tu correo para crear alertas');
      expect(reenvios, 1);
      expect(comprobaciones, 1);
    });

    testWidgets('con el correo verificado no hay aviso y + funciona',
        (tester) async {
      await montar(tester);

      expect(find.byKey(const Key('aviso-verificar-correo')), findsNothing);
      final boton = tester.widget<FloatingActionButton>(
        find.byKey(const Key('alerta-nueva')),
      );
      expect(boton.onPressed, isNotNull);
    });
  });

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
