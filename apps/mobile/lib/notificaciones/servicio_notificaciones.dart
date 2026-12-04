import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_datos;
import 'package:timezone/timezone.dart' as tz;

/// Contrato de las notificaciones para poder sustituirlo en las pruebas.
abstract interface class ServicioNotificaciones {
  Future<void> inicializar();

  Future<void> programarRecordatorio({
    required String titulo,
    required String cuerpo,
    required Duration demora,
  });

  Future<void> programarRecordatorioDiario({
    required String titulo,
    required String cuerpo,
    required int hora,
    required int minuto,
  });

  Future<void> cancelarRecordatorios();
}

/// Implementación con notificaciones locales del sistema (P3).
class ServicioNotificacionesLocal implements ServicioNotificaciones {
  ServicioNotificacionesLocal({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int _idDiario = 1000;
  static const int _idPrueba = 1001;
  static const String _canalId = 'recordatorios_precio';
  static const String _canalNombre = 'Recordatorios de precio';
  static const NotificationDetails _detalles = NotificationDetails(
    android: AndroidNotificationDetails(
      _canalId,
      _canalNombre,
      channelDescription:
          'Avisos de bajada de precio y recordatorios de Cazaofertas',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  bool _inicializado = false;

  @override
  Future<void> inicializar() async {
    if (_inicializado) return;
    tz_datos.initializeTimeZones();
    try {
      final zona = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zona.identifier));
    } catch (_) {
      // Si el dispositivo no expone la zona, tz.local queda en UTC.
    }
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );
    _inicializado = true;
  }

  @override
  Future<void> programarRecordatorio({
    required String titulo,
    required String cuerpo,
    required Duration demora,
  }) async {
    await inicializar();
    await _plugin.zonedSchedule(
      id: _idPrueba,
      title: titulo,
      body: cuerpo,
      scheduledDate: tz.TZDateTime.now(tz.local).add(demora),
      notificationDetails: _detalles,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> programarRecordatorioDiario({
    required String titulo,
    required String cuerpo,
    required int hora,
    required int minuto,
  }) async {
    await inicializar();
    final ahora = tz.TZDateTime.now(tz.local);
    var proxima = tz.TZDateTime(
      tz.local,
      ahora.year,
      ahora.month,
      ahora.day,
      hora,
      minuto,
    );
    if (!proxima.isAfter(ahora)) {
      proxima = proxima.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id: _idDiario,
      title: titulo,
      body: cuerpo,
      scheduledDate: proxima,
      notificationDetails: _detalles,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancelarRecordatorios() async {
    await inicializar();
    await _plugin.cancel(id: _idDiario);
    await _plugin.cancel(id: _idPrueba);
  }
}
