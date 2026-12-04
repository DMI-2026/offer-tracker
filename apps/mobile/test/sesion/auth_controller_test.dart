import 'package:cazaofertas/sesion/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayudas/fakes_firebase.dart';

void main() {
  late AuthRepositoryFake repository;
  late AuthController controller;

  setUp(() {
    repository = AuthRepositoryFake();
    controller = AuthController(repository);
  });

  tearDown(() async {
    controller.dispose();
    await repository.cerrar();
  });

  test('un nombre de una letra no llama a Firebase', () async {
    final ok = await controller.registrar(
      correo: 'jose@utez.edu.mx',
      contrasena: 'Offer2026!A',
      nombre: ' J ',
    );

    expect(ok, isFalse);
    expect(controller.error, 'Escribe tu nombre (mínimo 2 letras).');
    expect(repository.llamadasRegistro, 0);
  });

  test('un correo inválido no llama a Firebase', () async {
    final ok = await controller.iniciarSesion(
      correo: 'correo-sin-arroba',
      contrasena: 'Offer2026!A',
    );

    expect(ok, isFalse);
    expect(controller.error, 'Escribe un correo válido.');
    expect(repository.llamadasInicio, 0);
  });
}
