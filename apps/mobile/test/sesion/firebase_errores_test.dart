import 'package:cazaofertas/sesion/auth_failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('traduce los códigos de Firebase Auth a fallas de la app', () {
    final casos = <String, Type>{
      'invalid-credential': CredencialesInvalidas,
      'wrong-password': CredencialesInvalidas,
      'user-not-found': CredencialesInvalidas,
      'invalid-email': CredencialesInvalidas,
      'user-disabled': CredencialesInvalidas,
      'email-already-in-use': CorreoYaRegistrado,
      'weak-password': ContrasenaDebil,
      'too-many-requests': DemasiadosIntentos,
      'network-request-failed': SinConexionAuth,
      'codigo-nuevo': AuthDesconocida,
    };

    for (final MapEntry(key: codigo, value: tipo) in casos.entries) {
      expect(authFailureDesde(codigo).runtimeType, tipo, reason: codigo);
    }
  });
}
