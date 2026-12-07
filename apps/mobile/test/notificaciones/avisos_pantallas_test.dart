import 'package:cazaofertas/ajustes/ajustes_controller.dart';
import 'package:cazaofertas/ajustes/ajustes_page.dart';
import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/alertas_controller.dart';
import 'package:cazaofertas/alertas/alertas_page.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/diseno/preferencias_tema.dart';
import 'package:cazaofertas/main.dart';
import 'package:cazaofertas/notificaciones/servicio_avisos_push.dart';
import 'package:cazaofertas/onboarding/preferencias_onboarding.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ajustes/ayudas_falsas.dart';
import '../ayudas/fakes_firebase.dart';
import 'fakes_avisos.dart';

/// Avisos push en las pantallas: se explican antes de pedir el permiso, se
/// apagan desde Ajustes, tocar uno abre Alertas y cerrar sesión borra el token.
class _Alertas implements RepositorioAlertas {
  final alertas = <AlertaGuardada>[];

  @override
  Future<List<AlertaGuardada>> listar(String uid) async =>
      alertas.where((a) => a.uid == uid).toList();

  @override
  Future<void> crear(AlertaGuardada alerta) async => alertas.add(alerta);

  @override
  Future<void> actualizar(AlertaGuardada alerta) async {}

  @override
  Future<void> borrar(String id) async {}
}

class _Productos implements RepositorioProductos {
  @override
  Future<List<Oferta>> buscar(String consulta) async => const [];
}

void main() {
  group('Alertas', () {
    Future<void> montar(WidgetTester tester, AvisosDePrueba avisos) async {
      await avisos.servicio.iniciarSesion('u1');
      final controller = AlertasController(repositorio: _Alertas(), uid: 'u1');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: AlertasPage(
            uid: 'u1',
            controller: controller,
            avisos: avisos.servicio,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> crearAlerta(WidgetTester tester, String termino) async {
      await tester.tap(find.byKey(const Key('alerta-nueva')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('alerta-termino')), termino);
      await tester.enterText(find.byKey(const Key('alerta-precio')), '2499');
      await tester.tap(find.byKey(const Key('alerta-guardar')));
      await tester.pumpAndSettle();
    }

    testWidgets('el encabezado dice cuándo llega el aviso', (tester) async {
      await montar(tester, AvisosDePrueba());

      expect(find.textContaining('Cada 30 minutos'), findsOneWidget);
      expect(find.textContaining('llega a tu precio objetivo'), findsOneWidget);
      // Con los avisos activos no se ofrece activarlos.
      expect(find.byKey(const Key('alertas-activar-avisos')), findsNothing);
    });

    testWidgets(
        'al crear la primera alerta explica los avisos antes de pedir el '
        'permiso y los activa si se concede', (tester) async {
      final avisos = AvisosDePrueba(
        permiso: EstadoPermisoNotificaciones.denegado,
      );
      await montar(tester, avisos);
      expect(find.byKey(const Key('alertas-activar-avisos')), findsOneWidget);

      await crearAlerta(tester, 'Monitor');

      expect(find.text('Avisos de precio'), findsOneWidget);
      expect(find.textContaining('Te avisamos cuando una oferta llegue'),
          findsOneWidget);
      expect(avisos.permisos.solicitudes, 0);

      await tester.tap(find.text('Permitir'));
      await tester.pumpAndSettle();

      expect(avisos.permisos.solicitudes, 1);
      expect(avisos.registro.dispositivos.keys, ['u1']);
      expect(find.text('Avisos de precio activados.'), findsOneWidget);
      expect(find.byKey(const Key('alertas-activar-avisos')), findsNothing);
    });

    testWidgets('si se dice «Ahora no» no pide el permiso ni vuelve a ofrecer',
        (tester) async {
      final avisos = AvisosDePrueba(
        permiso: EstadoPermisoNotificaciones.denegado,
      );
      await montar(tester, avisos);

      await crearAlerta(tester, 'Monitor');
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();

      expect(avisos.permisos.solicitudes, 0);
      expect(avisos.registro.dispositivos, isEmpty);

      await crearAlerta(tester, 'Teclado');
      expect(find.text('Avisos de precio'), findsNothing);
    });
  });

  group('Ajustes', () {
    Future<void> montar(WidgetTester tester, AvisosDePrueba avisos) async {
      await avisos.servicio.iniciarSesion('u1');
      final controller = AjustesController(
        notificaciones: NotificacionesFalsas(),
        permisos: avisos.permisos,
        preferencias: PreferenciasFalsas(),
      );
      await controller.cargar();
      await tester.pumpWidget(
        MaterialApp(
          home: AjustesPage(controller: controller, avisos: avisos.servicio),
        ),
      );
      await tester.pumpAndSettle();
    }

    SwitchListTile interruptor(WidgetTester tester) => tester.widget(
          find.byKey(const Key('ajustes-avisos-precio')),
        );

    testWidgets('el recordatorio diario y los avisos de precio son distintos',
        (tester) async {
      await montar(tester, AvisosDePrueba());

      expect(find.text('Avisos de precio'), findsOneWidget);
      expect(find.textContaining('revisamos cada 30 min'), findsOneWidget);
      expect(
        find.text('Recordatorio local todos los días a las 9:00'),
        findsOneWidget,
      );
      expect(interruptor(tester).value, isTrue);
    });

    testWidgets('apagar los avisos borra el token del teléfono',
        (tester) async {
      final avisos = AvisosDePrueba();
      await montar(tester, avisos);

      await tester.tap(find.byKey(const Key('ajustes-avisos-precio')));
      await tester.pumpAndSettle();

      expect(avisos.registro.dispositivos, isEmpty);
      expect(avisos.preferencias.desactivados, isTrue);
      expect(interruptor(tester).value, isFalse);
      expect(find.text('Avisos de precio desactivados.'), findsOneWidget);
    });

    testWidgets('encender los avisos explica antes de pedir el permiso',
        (tester) async {
      final avisos = AvisosDePrueba(
        permiso: EstadoPermisoNotificaciones.denegado,
        alSolicitar: EstadoPermisoNotificaciones.denegado,
      );
      await montar(tester, avisos);

      await tester.tap(find.byKey(const Key('ajustes-avisos-precio')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Te avisamos cuando una oferta llegue'),
          findsOneWidget);
      expect(avisos.permisos.solicitudes, 0);

      await tester.tap(find.text('Permitir'));
      await tester.pumpAndSettle();

      expect(avisos.permisos.solicitudes, 1);
      expect(avisos.registro.dispositivos, isEmpty);
      expect(
          find.text('No se activaron los avisos de precio.'), findsOneWidget);
    });

    testWidgets('con el permiso bloqueado ofrece abrir los ajustes',
        (tester) async {
      final avisos = AvisosDePrueba(
        permiso: EstadoPermisoNotificaciones.denegadoPermanentemente,
      );
      await montar(tester, avisos);

      await tester.tap(find.byKey(const Key('ajustes-avisos-precio')));
      await tester.pumpAndSettle();
      expect(find.text('Notificaciones bloqueadas'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Abrir ajustes'));
      await tester.pumpAndSettle();

      expect(avisos.permisos.ajustesAbiertos, 1);
      expect(avisos.permisos.solicitudes, 0);
    });
  });

  group('App', () {
    Future<(AvisosDePrueba, AuthRepositoryFake)> montar(
      WidgetTester tester,
    ) async {
      final avisos = AvisosDePrueba();
      final auth = AuthRepositoryFake(
        inicial: const UsuarioSesion(
          id: 'uid-prueba',
          correo: 'jose@utez.edu.mx',
          nombre: 'José',
          correoVerificado: true,
        ),
      );
      await tester.pumpWidget(
        CazaofertasApp(
          repositorio: _Productos(),
          authRepository: auth,
          repositorioOfertasNube: OfertasNubeFake(),
          repositorioAlertas: _Alertas(),
          preferenciasTema: PreferenciasTemaMemoria(),
          preferenciasOnboarding: PreferenciasOnboardingMemoria(visto: true),
          avisos: avisos.servicio,
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      return (avisos, auth);
    }

    int seleccionada(WidgetTester tester) =>
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

    testWidgets('con sesión registra el teléfono y tocar un aviso abre Alertas',
        (tester) async {
      final (avisos, _) = await montar(tester);
      expect(avisos.registro.dispositivos.keys, ['uid-prueba']);
      expect(seleccionada(tester), 0);

      avisos.mensajeria.tocados.add(const AvisoPush(alertaId: 'uid-prueba_0'));
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(seleccionada(tester), 3);
    });

    testWidgets('cerrar sesión borra el dispositivo antes de salir',
        (tester) async {
      final (avisos, _) = await montar(tester);

      await tester.tap(find.text('Cuenta').last);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(seleccionada(tester), 4);
      await tester.tap(find.byTooltip('Cerrar sesión'));
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(avisos.registro.dispositivos, isEmpty);
      expect(avisos.mensajeria.tokensBorrados, 1);
      expect(avisos.servicio.activos, isFalse);
    });
  });
}
