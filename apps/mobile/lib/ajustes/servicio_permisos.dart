import 'package:permission_handler/permission_handler.dart';

/// Los tres estados que exige el enunciado para cada permiso.
enum EstadoPermisoNotificaciones {
  concedido,
  denegado,
  denegadoPermanentemente,
}

/// Contrato de permisos para sustituirlo por un doble en las pruebas.
abstract interface class ServicioPermisos {
  Future<EstadoPermisoNotificaciones> estadoNotificaciones();

  Future<EstadoPermisoNotificaciones> solicitarNotificaciones();

  Future<void> abrirAjustesDelSistema();
}

class ServicioPermisosDispositivo implements ServicioPermisos {
  EstadoPermisoNotificaciones _mapear(PermissionStatus estado) {
    if (estado.isGranted || estado.isLimited) {
      return EstadoPermisoNotificaciones.concedido;
    }
    if (estado.isPermanentlyDenied || estado.isRestricted) {
      return EstadoPermisoNotificaciones.denegadoPermanentemente;
    }
    return EstadoPermisoNotificaciones.denegado;
  }

  @override
  Future<EstadoPermisoNotificaciones> estadoNotificaciones() async {
    return _mapear(await Permission.notification.status);
  }

  @override
  Future<EstadoPermisoNotificaciones> solicitarNotificaciones() async {
    return _mapear(await Permission.notification.request());
  }

  @override
  Future<void> abrirAjustesDelSistema() => openAppSettings();
}
