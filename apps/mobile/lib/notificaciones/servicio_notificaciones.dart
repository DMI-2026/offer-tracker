import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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

  Future<void> cancelarRecordatorio();
}

/// Implementación con notificaciones locales del sistema (P3).
class ServicioNotificacionesLocal implements ServicioNotificaciones {
  ServicioNotificacionesLocal({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int _idRecordatorio = 1001;
  static const String _canalId = 'recordatorios_precio';
  static const String _canalNombre = 'Recordatorios de precio';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _inicializado = false;

  @override
  Future<void> inicializar() async {
    if (_inicializado) return;
    tz_datos.initializeTimeZones();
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
      id: _idRecordatorio,
      title: titulo,
      body: cuerpo,
      scheduledDate: tz.TZDateTime.now(tz.local).add(demora),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _canalId,
          _canalNombre,
          channelDescription:
              'Avisos de bajada de precio y recordatorios de Cazaofertas',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancelarRecordatorio() async {
    await inicializar();
    await _plugin.cancel(id: _idRecordatorio);
  }
}
