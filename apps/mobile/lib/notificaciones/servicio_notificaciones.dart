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

/// Muestra en pantalla un aviso de precio que llegó por push (FCM) mientras
/// la app está abierta; en segundo plano lo muestra el sistema.
abstract interface class MostradorAvisos {
  /// Crea el canal Android `avisos_precio` que usa el servidor.
  Future<void> prepararCanalAvisos();

  Future<void> mostrarAvisoPrecio({
    required String titulo,
    required String cuerpo,
  });
}

/// Implementación con notificaciones locales del sistema (P3): el
/// recordatorio diario local y los avisos de precio en primer plano.
class ServicioNotificacionesLocal
    implements ServicioNotificaciones, MostradorAvisos {
  ServicioNotificacionesLocal({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int _idDiario = 1000;
  static const int _idPrueba = 1001;
  static const int _idAvisoBase = 2000;
  static const String _canalId = 'recordatorios_precio';
  static const String _canalNombre = 'Recordatorios de precio';

  /// Debe coincidir con `CANAL_ANDROID` de apps/api/src/servicios/avisosServicio.js.
  static const String canalAvisosId = 'avisos_precio';
  static const String _canalAvisosNombre = 'Avisos de precio';
  static const String _canalAvisosDescripcion =
      'Cuando una oferta del día llega al precio objetivo de una de tus alertas';
  static const NotificationDetails _detalles = NotificationDetails(
    android: AndroidNotificationDetails(
      _canalId,
      _canalNombre,
      channelDescription:
          'Recordatorio diario local para revisar tus ofertas (no es un aviso de precio)',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );
  static const NotificationDetails _detallesAvisos = NotificationDetails(
    android: AndroidNotificationDetails(
      canalAvisosId,
      _canalAvisosNombre,
      channelDescription: _canalAvisosDescripcion,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  int _avisosMostrados = 0;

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

  @override
  Future<void> prepararCanalAvisos() async {
    await inicializar();
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            canalAvisosId,
            _canalAvisosNombre,
            description: _canalAvisosDescripcion,
            importance: Importance.high,
          ),
        );
  }

  @override
  Future<void> mostrarAvisoPrecio({
    required String titulo,
    required String cuerpo,
  }) async {
    await prepararCanalAvisos();
    // Hasta 50 avisos distintos a la vez; el 51.º reemplaza al primero.
    final id = _idAvisoBase + (_avisosMostrados++ % 50);
    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: _detallesAvisos,
    );
  }
}
