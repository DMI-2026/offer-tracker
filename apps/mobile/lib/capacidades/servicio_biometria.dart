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

  @override
  Future<bool> disponible() async {
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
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
