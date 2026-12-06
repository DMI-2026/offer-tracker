import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import 'registro.dart';

/// Activa App Check (#39) para que Firestore y Storage puedan exigir que las
/// peticiones vengan de esta app y no de un cliente con la configuración
/// pública. En release usa Play Integrity (Android) y DeviceCheck (iOS); en
/// depuración, el proveedor de depuración, cuyo token se registra en la
/// consola. La exigencia (enforcement) se enciende en la consola de Firebase;
/// ver SECURITY.md.
///
/// Un fallo nunca impide arrancar: sin token, las peticiones siguen igual
/// mientras la consola no exija App Check.
Future<void> activarAppCheck({
  FirebaseAppCheck? appCheck,
  bool depuracion = kDebugMode,
}) async {
  try {
    await (appCheck ?? FirebaseAppCheck.instance).activate(
      providerAndroid: depuracion
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: depuracion
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
    );
  } catch (error) {
    registrarFallo('No se pudo activar App Check', error);
  }
}
