import 'package:cazaofertas/models/auth_failure.dart';
import 'package:cazaofertas/repositories/firebase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('authFailureDesde traduce los códigos de Firebase Auth', () {
    final casos = <String, Type>{
      'invalid-credential': CredencialesInvalidas,
      'wrong-password': CredencialesInvalidas,
      'user-not-found': CredencialesInvalidas,
      'invalid-email': CredencialesInvalidas,
      'email-already-in-use': CorreoYaRegistrado,
      'weak-password': ContrasenaDebil,
      'too-many-requests': DemasiadosIntentos,
      'network-request-failed': SinConexion,
      'operation-not-allowed': OperacionNoPermitida,
      'algo-nuevo': AuthDesconocida,
    };

    casos.forEach((codigo, tipo) {
      test('$codigo -> $tipo', () {
        expect(authFailureDesde(codigo).runtimeType, tipo);
      });
    });
  });
}
