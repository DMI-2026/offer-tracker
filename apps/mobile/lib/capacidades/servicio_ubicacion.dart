import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import 'estado_permiso.dart';

class PosicionAproximada {
  const PosicionAproximada({required this.latitud, required this.longitud});

  final double latitud;
  final double longitud;
}

/// P2: ubicación en primer plano. Solo se pide cuando el usuario toca la acción
/// «Usar mi ubicación»; si se niega o el GPS está apagado, la vista ofrece una
/// zona manual. No se usa ACCESS_FINE_LOCATION.
abstract interface class ServicioUbicacion {
  Future<bool> servicioActivo();
  Future<EstadoPermiso> estado();
  Future<EstadoPermiso> solicitar();
  Future<PosicionAproximada?> obtener();
  Future<void> abrirAjustes();
  Future<void> abrirAjustesDelSistema();
}

class ServicioUbicacionDispositivo implements ServicioUbicacion {
  static EstadoPermiso _mapear(PermissionStatus estado) => switch (estado) {
        PermissionStatus.granted ||
        PermissionStatus.provisional =>
          EstadoPermiso.concedido,
        PermissionStatus.permanentlyDenied =>
          EstadoPermiso.denegadoPermanentemente,
        PermissionStatus.restricted => EstadoPermiso.noSoportado,
        _ => EstadoPermiso.denegado,
      };

  @override
  Future<bool> servicioActivo() => Geolocator.isLocationServiceEnabled();

  @override
  Future<EstadoPermiso> estado() async =>
      _mapear(await Permission.locationWhenInUse.status);

  @override
  Future<EstadoPermiso> solicitar() async =>
      _mapear(await Permission.locationWhenInUse.request());

  @override
  Future<void> abrirAjustes() => openAppSettings();

  @override
  Future<void> abrirAjustesDelSistema() => Geolocator.openLocationSettings();

  @override
  Future<PosicionAproximada?> obtener() async {
    if (!await servicioActivo()) return null;
    var permiso = await estado();
    if (permiso != EstadoPermiso.concedido) {
      permiso = await solicitar();
      if (permiso != EstadoPermiso.concedido) return null;
    }
    final posicion = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return PosicionAproximada(
      latitud: posicion.latitude,
      longitud: posicion.longitude,
    );
  }
}
