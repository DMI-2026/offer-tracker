import 'package:cazaofertas/ajustes/ajustes_controller.dart';
import 'package:cazaofertas/ajustes/ajustes_page.dart';
import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_falsas.dart';

void main() {
  Future<void> montar(
    WidgetTester tester, {
    required AjustesController controller,
  }) async {
    await controller.cargar();
    await tester.pumpWidget(
      MaterialApp(home: AjustesPage(controller: controller)),
    );
    await tester.pumpAndSettle();
  }

  AjustesController crear({
    bool activo = false,
    EstadoPermisoNotificaciones estado = EstadoPermisoNotificaciones.denegado,
    EstadoPermisoNotificaciones alSolicitar =
        EstadoPermisoNotificaciones.concedido,
    NotificacionesFalsas? notificaciones,
    PermisosFalsos? permisos,
    PreferenciasFalsas? preferencias,
  }) {
    return AjustesController(
      notificaciones: notificaciones ?? NotificacionesFalsas(),
      permisos:
          permisos ?? PermisosFalsos(estado: estado, alSolicitar: alSolicitar),
      preferencias: preferencias ?? PreferenciasFalsas(activo: activo),
    );
  }

  testWidgets('muestra el interruptor y el aviso de privacidad', (
    tester,
  ) async {
    final controller = crear(estado: EstadoPermisoNotificaciones.concedido);
    await montar(tester, controller: controller);

    expect(find.text('Recordatorio de precios'), findsOneWidget);
    expect(find.text('Permiso concedido.'), findsOneWidget);
    expect(find.text('Privacidad y permisos'), findsOneWidget);

    await tester.ensureVisible(find.text('Aviso de privacidad'));
    await tester.tap(find.text('Aviso de privacidad'));
    await tester.pumpAndSettle();

    expect(find.textContaining('LFPDPPP'), findsOneWidget);
    // #108: no se promete un correo que no existe.
    expect(find.textContaining('correo del equipo'), findsNothing);
  });

  testWidgets(
      '#108 la tarjeta de perfil no muestra un «editar» que no hace '
      'nada', (tester) async {
    await montar(tester, controller: crear());

    expect(find.byIcon(Icons.edit_outlined), findsNothing);
  });

  testWidgets('explica antes de pedir el permiso y respeta la negación', (
    tester,
  ) async {
    final permisos = PermisosFalsos(
      estado: EstadoPermisoNotificaciones.denegado,
      alSolicitar: EstadoPermisoNotificaciones.denegado,
    );
    final controller = crear(permisos: permisos);
    await montar(tester, controller: controller);

    await tester.tap(find.text('Recordatorio de precios'));
    await tester.pumpAndSettle();

    expect(find.text('Activar notificaciones'), findsOneWidget);
    expect(permisos.solicitudes, 0);

    await tester.tap(find.text('Permitir'));
    await tester.pumpAndSettle();

    expect(permisos.solicitudes, 1);
    expect(
      find.textContaining('Sin permiso no podemos enviarte el recordatorio'),
      findsOneWidget,
    );
    expect(controller.recordatorioActivo, isFalse);
  });

  testWidgets('muestra el permiso bloqueado y abre los ajustes del sistema', (
    tester,
  ) async {
    final permisos = PermisosFalsos(
      estado: EstadoPermisoNotificaciones.denegadoPermanentemente,
    );
    final controller = crear(permisos: permisos);
    await montar(tester, controller: controller);

    expect(find.text('Permiso bloqueado en el sistema.'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Abrir ajustes'));
    await tester.pumpAndSettle();

    expect(permisos.ajustesAbiertos, 1);
  });

  testWidgets('activa el recordatorio cuando el permiso ya está concedido', (
    tester,
  ) async {
    final preferencias = PreferenciasFalsas();
    final controller = crear(
      estado: EstadoPermisoNotificaciones.concedido,
      preferencias: preferencias,
    );
    await montar(tester, controller: controller);

    await tester.tap(find.text('Recordatorio de precios'));
    await tester.pumpAndSettle();

    expect(controller.recordatorioActivo, isTrue);
    expect(preferencias.activo, isTrue);
    expect(find.text('Recordatorio activado.'), findsOneWidget);
  });

  testWidgets('envía el recordatorio de prueba desde Ajustes', (tester) async {
    final notificaciones = NotificacionesFalsas();
    final controller = crear(
      activo: true,
      estado: EstadoPermisoNotificaciones.concedido,
      notificaciones: notificaciones,
    );
    await montar(tester, controller: controller);

    final boton = find.text('Enviar recordatorio de prueba');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(notificaciones.programados, 1);
    expect(
      find.textContaining('El recordatorio llegará en 5 segundos'),
      findsOneWidget,
    );
  });
}
