import 'package:cazaofertas/ajustes/ajustes_controller.dart';
import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_falsas.dart';

void main() {
  late NotificacionesFalsas notificaciones;
  late PermisosFalsos permisos;
  late PreferenciasFalsas preferencias;
  late AjustesController controller;

  AjustesController crear({
    bool activo = false,
    EstadoPermisoNotificaciones estado = EstadoPermisoNotificaciones.denegado,
    EstadoPermisoNotificaciones alSolicitar =
        EstadoPermisoNotificaciones.concedido,
  }) {
    notificaciones = NotificacionesFalsas();
    permisos = PermisosFalsos(estado: estado, alSolicitar: alSolicitar);
    preferencias = PreferenciasFalsas(activo: activo);
    return AjustesController(
      notificaciones: notificaciones,
      permisos: permisos,
      preferencias: preferencias,
    );
  }

  test(
    'carga el recordatorio activo solo si el permiso está concedido',
    () async {
      controller = crear(
        activo: true,
        estado: EstadoPermisoNotificaciones.concedido,
      );

      await controller.cargar();

      expect(controller.recordatorioActivo, isTrue);
      expect(controller.estadoPermiso, EstadoPermisoNotificaciones.concedido);
      expect(controller.cargado, isTrue);
    },
  );

  test(
    'desactiva el recordatorio si el permiso ya no está concedido',
    () async {
      controller = crear(
        activo: true,
        estado: EstadoPermisoNotificaciones.denegado,
      );

      await controller.cargar();

      expect(controller.recordatorioActivo, isFalse);
      expect(preferencias.activo, isFalse);
      expect(notificaciones.cancelados, 1);
    },
  );

  test('activa el recordatorio cuando el usuario concede el permiso', () async {
    controller = crear(
      estado: EstadoPermisoNotificaciones.denegado,
      alSolicitar: EstadoPermisoNotificaciones.concedido,
    );
    await controller.cargar();

    final resultado = await controller.cambiarRecordatorio(true);

    expect(resultado, ResultadoRecordatorio.activado);
    expect(controller.recordatorioActivo, isTrue);
    expect(preferencias.activo, isTrue);
    expect(permisos.solicitudes, 1);
    expect(notificaciones.diariosProgramados, 1);
    expect(notificaciones.horaDiaria, 9);
    expect(notificaciones.minutoDiario, 0);
  });

  test(
    'revierte la activación si no puede programar el recordatorio diario',
    () async {
      controller = crear(estado: EstadoPermisoNotificaciones.concedido);
      notificaciones.fallarAlProgramarDiario = true;
      await controller.cargar();

      final resultado = await controller.cambiarRecordatorio(true);

      expect(resultado, ResultadoRecordatorio.error);
      expect(controller.recordatorioActivo, isFalse);
      expect(preferencias.activo, isFalse);
    },
  );

  test('no activa el recordatorio si el permiso queda denegado', () async {
    controller = crear(alSolicitar: EstadoPermisoNotificaciones.denegado);
    await controller.cargar();

    final resultado = await controller.cambiarRecordatorio(true);

    expect(resultado, ResultadoRecordatorio.permisoDenegado);
    expect(controller.recordatorioActivo, isFalse);
    expect(preferencias.activo, isFalse);
  });

  test('informa cuando el permiso está denegado permanentemente', () async {
    controller = crear(
      alSolicitar: EstadoPermisoNotificaciones.denegadoPermanentemente,
    );
    await controller.cargar();

    final resultado = await controller.cambiarRecordatorio(true);

    expect(resultado, ResultadoRecordatorio.permisoDenegadoPermanentemente);
    expect(
      controller.estadoPermiso,
      EstadoPermisoNotificaciones.denegadoPermanentemente,
    );
    expect(controller.recordatorioActivo, isFalse);
    expect(preferencias.activo, isFalse);
  });

  test('desactivar cancela el recordatorio programado', () async {
    controller = crear(
      activo: true,
      estado: EstadoPermisoNotificaciones.concedido,
    );
    await controller.cargar();

    final resultado = await controller.cambiarRecordatorio(false);

    expect(resultado, ResultadoRecordatorio.desactivado);
    expect(preferencias.activo, isFalse);
    expect(notificaciones.cancelados, 1);
  });

  test('programa el recordatorio de prueba a los 5 segundos', () async {
    controller = crear(
      activo: true,
      estado: EstadoPermisoNotificaciones.concedido,
    );
    await controller.cargar();

    final enviado = await controller.enviarRecordatorioPrueba();

    expect(enviado, isTrue);
    expect(notificaciones.programados, 1);
    expect(notificaciones.ultimaDemora, const Duration(seconds: 5));
    expect(notificaciones.ultimoTitulo, 'Recordatorio de Cazaofertas');
  });

  test('no programa el recordatorio de prueba si está desactivado', () async {
    controller = crear();

    await controller.cargar();
    final enviado = await controller.enviarRecordatorioPrueba();

    expect(enviado, isFalse);
    expect(notificaciones.programados, 0);
  });
}
