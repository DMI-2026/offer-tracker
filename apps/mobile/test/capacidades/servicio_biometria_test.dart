import 'package:cazaofertas/capacidades/servicio_biometria.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

/// Doble de local_auth: el teléfono puede tener sensor (canCheckBiometrics)
/// sin ninguna huella o rostro registrado.
class _LocalAuthFalso implements LocalAuthentication {
  _LocalAuthFalso({
    this.soportado = true,
    this.sensor = true,
    this.registradas = const [],
  });

  final bool soportado;
  final bool sensor;
  final List<BiometricType> registradas;
  final bool resultado = true;
  int autenticaciones = 0;

  @override
  Future<bool> isDeviceSupported() async => soportado;

  @override
  Future<bool> get canCheckBiometrics async => sensor;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => registradas;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const <Object>[],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    autenticaciones++;
    return resultado;
  }

  @override
  Future<bool> stopAuthentication() async => true;
}

void main() {
  test('con sensor pero sin huellas registradas no está disponible', () async {
    final auth = _LocalAuthFalso(sensor: true, registradas: const []);
    final servicio = ServicioBiometriaDispositivo(localAuth: auth);

    expect(await servicio.disponible(), isFalse);
    // Sin biometría no se lanza un diálogo que siempre fallaría.
    expect(await servicio.autenticar(razon: 'Confirmar'), isFalse);
    expect(auth.autenticaciones, 0);
  });

  test('con una huella registrada está disponible y autentica', () async {
    final auth = _LocalAuthFalso(
      registradas: const [BiometricType.fingerprint],
    );
    final servicio = ServicioBiometriaDispositivo(localAuth: auth);

    expect(await servicio.disponible(), isTrue);
    expect(await servicio.autenticar(razon: 'Confirmar'), isTrue);
    expect(auth.autenticaciones, 1);
  });

  test('si el dispositivo no lo soporta no está disponible', () async {
    final servicio = ServicioBiometriaDispositivo(
      localAuth: _LocalAuthFalso(
        soportado: false,
        registradas: const [BiometricType.strong],
      ),
    );

    expect(await servicio.disponible(), isFalse);
  });
}
