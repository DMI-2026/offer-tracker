import 'package:local_auth/local_auth.dart';

/// O1: confirmar una acción sensible con biometría y ofrecer alternativa.
abstract interface class ServicioBiometria {
  Future<bool> disponible();
  Future<bool> autenticar({required String razon});
}

class ServicioBiometriaDispositivo implements ServicioBiometria {
  ServicioBiometriaDispositivo({LocalAuthentication? localAuth})
      : _auth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// Solo hay biometría si el equipo la soporta y tiene al menos una huella o
  /// rostro registrado. `canCheckBiometrics` es `true` con el sensor aunque no
  /// haya nada registrado, y entonces la confirmación siempre fallaba; sin
  /// biometría la pantalla ofrece su diálogo de confirmación.
  @override
  Future<bool> disponible() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> autenticar({required String razon}) async {
    if (!await disponible()) return false;
    try {
      return await _auth.authenticate(
        localizedReason: razon,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
