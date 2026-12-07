import 'dart:io';

import 'package:cazaofertas/notificaciones/servicio_notificaciones.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

/// #52: ServicioNotificacionesLocal con un plugin falso que registra lo que
/// se programa (sin canales de plataforma).
class _Programada {
  _Programada(this.id, this.titulo, this.cuerpo, this.fecha, this.detalles,
      this.modo, this.repetir);

  final int id;
  final String? titulo;
  final String? cuerpo;
  final tz.TZDateTime fecha;
  final NotificationDetails detalles;
  final AndroidScheduleMode modo;
  final DateTimeComponents? repetir;
}

class _PluginFalso implements FlutterLocalNotificationsPlugin {
  _PluginFalso({this.fallosAlIniciar = 0});

  int fallosAlIniciar;
  final inicios = <InitializationSettings>[];
  final programadas = <_Programada>[];
  final canceladas = <int>[];

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async {
    inicios.add(settings);
    if (fallosAlIniciar > 0) {
      fallosAlIniciar--;
      throw StateError('canal no disponible');
    }
    return true;
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    programadas.add(_Programada(id, title, body, scheduledDate,
        notificationDetails, androidScheduleMode, matchDateTimeComponents));
  }

  @override
  Future<void> cancel({required int id, String? tag}) async =>
      canceladas.add(id);

  final mostradas = <(int, String?, String?, NotificationDetails?)>[];

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async =>
      mostradas.add((id, title, body, notificationDetails));

  // En las pruebas no hay plataforma Android: el canal se omite.
  @override
  T? resolvePlatformSpecificImplementation<
          T extends FlutterLocalNotificationsPlatform>() =>
      null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('inicializa una sola vez y sin pedir permisos al arrancar', () async {
    final plugin = _PluginFalso();
    final servicio = ServicioNotificacionesLocal(plugin: plugin);

    await servicio.inicializar();
    await servicio.inicializar();

    expect(plugin.inicios, hasLength(1));
    final ajustes = plugin.inicios.single;
    expect(ajustes.android!.defaultIcon, '@mipmap/ic_launcher');
    expect(ajustes.iOS!.requestAlertPermission, isFalse);
    expect(ajustes.iOS!.requestBadgePermission, isFalse);
    expect(ajustes.iOS!.requestSoundPermission, isFalse);
  });

  test('si el plugin falla al iniciar, el error sube y se reintenta después',
      () async {
    final plugin = _PluginFalso(fallosAlIniciar: 1);
    final servicio = ServicioNotificacionesLocal(plugin: plugin);

    await expectLater(servicio.inicializar(), throwsStateError);
    await servicio.inicializar();

    expect(plugin.inicios, hasLength(2));
  });

  test('programa el recordatorio con la demora pedida y alarma inexacta',
      () async {
    final plugin = _PluginFalso();
    final servicio = ServicioNotificacionesLocal(plugin: plugin);
    await servicio.inicializar();
    final antes = tz.TZDateTime.now(tz.local);

    await servicio.programarRecordatorio(
      titulo: 'Bajó el precio',
      cuerpo: 'Audífonos a \$499',
      demora: const Duration(minutes: 5),
    );

    final programada = plugin.programadas.single;
    expect(programada.id, 1001);
    expect((programada.titulo, programada.cuerpo),
        ('Bajó el precio', 'Audífonos a \$499'));
    final demora = programada.fecha.difference(antes);
    expect(demora, greaterThanOrEqualTo(const Duration(minutes: 5)));
    expect(demora, lessThan(const Duration(minutes: 5, seconds: 5)));
    // Sin SCHEDULE_EXACT_ALARM: el permiso no está en el manifest (#41).
    expect(programada.modo, AndroidScheduleMode.inexactAllowWhileIdle);
    expect(programada.repetir, isNull);
    expect(programada.detalles.android!.channelId, 'recordatorios_precio');
  });

  test('el diario se repite a la hora pedida y, si ya pasó hoy, empieza mañana',
      () async {
    final plugin = _PluginFalso();
    final servicio = ServicioNotificacionesLocal(plugin: plugin);
    await servicio.inicializar();
    final ahora = tz.TZDateTime.now(tz.local);
    final haceUnMinuto = ahora.subtract(const Duration(minutes: 1));

    await servicio.programarRecordatorioDiario(
      titulo: 'Revisa tus alertas',
      cuerpo: 'Hay ofertas nuevas',
      hora: haceUnMinuto.hour,
      minuto: haceUnMinuto.minute,
    );

    final programada = plugin.programadas.single;
    expect(programada.id, 1000);
    expect((programada.fecha.hour, programada.fecha.minute),
        (haceUnMinuto.hour, haceUnMinuto.minute));
    expect(programada.fecha.isAfter(ahora), isTrue);
    // Ya pasó hoy: la primera vez es en ~24 h, no dentro de un minuto.
    expect(programada.fecha.difference(ahora),
        greaterThan(const Duration(hours: 23)));
    expect(programada.repetir, DateTimeComponents.time);
    expect(programada.modo, AndroidScheduleMode.inexactAllowWhileIdle);
  });

  test('el diario de una hora que aún no llega se programa para hoy', () async {
    final plugin = _PluginFalso();
    final servicio = ServicioNotificacionesLocal(plugin: plugin);
    await servicio.inicializar();
    final ahora = tz.TZDateTime.now(tz.local);
    final enDosMinutos = ahora.add(const Duration(minutes: 2));

    await servicio.programarRecordatorioDiario(
      titulo: 'Revisa tus alertas',
      cuerpo: 'Hay ofertas nuevas',
      hora: enDosMinutos.hour,
      minuto: enDosMinutos.minute,
    );

    final espera = plugin.programadas.single.fecha.difference(ahora);
    expect(espera, greaterThan(Duration.zero));
    expect(espera, lessThanOrEqualTo(const Duration(minutes: 2)));
  });

  test('cancelar quita el diario y el de prueba', () async {
    final plugin = _PluginFalso();
    await ServicioNotificacionesLocal(plugin: plugin).cancelarRecordatorios();

    expect(plugin.canceladas, [1000, 1001]);
    expect(plugin.inicios, hasLength(1));
  });

  test('el recordatorio usa su canal y dice que es un recordatorio', () async {
    final plugin = _PluginFalso();
    final servicio = ServicioNotificacionesLocal(plugin: plugin);

    await servicio.programarRecordatorio(
      titulo: 't',
      cuerpo: 'c',
      demora: const Duration(seconds: 5),
    );

    final android = plugin.programadas.single.detalles.android!;
    expect(android.channelId, 'recordatorios_precio');
    expect(android.channelDescription, contains('Recordatorio'));
    expect(android.channelDescription, contains('no es un aviso de precio'));
  });

  test('un aviso push en primer plano se muestra en el canal avisos_precio',
      () async {
    final plugin = _PluginFalso();
    final servicio = ServicioNotificacionesLocal(plugin: plugin);

    await servicio.mostrarAvisoPrecio(titulo: 'Bajó', cuerpo: 'Amazon');
    await servicio.mostrarAvisoPrecio(titulo: 'Bajó otra', cuerpo: 'Liverpool');

    expect(plugin.mostradas, hasLength(2));
    final (id, titulo, cuerpo, detalles) = plugin.mostradas.first;
    expect((titulo, cuerpo), ('Bajó', 'Amazon'));
    // Dos avisos no se pisan entre sí ni pisan los recordatorios.
    expect(id, isNot(plugin.mostradas.last.$1));
    expect(id, isNot(anyOf(1000, 1001)));
    expect(detalles!.android!.channelId, 'avisos_precio');
    expect(detalles.android!.channelName, 'Avisos de precio');
    expect(ServicioNotificacionesLocal.canalAvisosId, 'avisos_precio');
  });

  test('el canal de avisos es el mismo que manda la API', () {
    final api =
        File('../api/src/servicios/avisosServicio.js').readAsStringSync();
    expect(
      api,
      contains(
          "CANAL_ANDROID = '${ServicioNotificacionesLocal.canalAvisosId}'"),
    );
  });
}
