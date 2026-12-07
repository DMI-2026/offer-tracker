import 'package:cazaofertas/sesion/auth_controller.dart';
import 'package:cazaofertas/sesion/auth_failure.dart';
import 'package:flutter/services.dart';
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

  test('el login acepta contraseñas de más de 64 caracteres', () async {
    final ok = await controller.iniciarSesion(
      correo: 'jose@utez.edu.mx',
      contrasena: 'a' * 100,
    );

    expect(ok, isTrue);
    expect(repository.llamadasInicio, 1);
  });

  test('en «olvidé», un correo que Firebase rechaza dice «correo válido»',
      () async {
    repository.errorSiguiente = const CorreoInvalido();

    final ok = await controller.recuperarContrasena('jose@utez.edu.mx');

    expect(ok, isFalse);
    expect(controller.error, 'Escribe un correo válido.');
  });

  test('un error que no es de Firebase no deja la pantalla trabada', () async {
    repository.errorSiguiente = PlatformException(code: 'channel-error');

    final ok = await controller.iniciarSesion(
      correo: 'jose@utez.edu.mx',
      contrasena: 'Offer2026!A',
    );

    expect(ok, isFalse);
    expect(controller.cargando, isFalse);
    expect(controller.error, 'No pudimos completar la operación.');
    expect(
      await controller.reenviarVerificacion(),
      'No pudimos completar la operación.',
    );
    expect(
      await controller.comprobarVerificacion(),
      'No pudimos completar la operación.',
    );
  });

  group('aviso del correo de verificación al registrar', () {
    Future<void> registrar() async {
      final ok = await controller.registrar(
        correo: 'nueva@utez.edu.mx',
        contrasena: 'Offer2026!A',
        nombre: 'Nueva',
      );
      expect(ok, isTrue);
    }

    test('si salió, pide revisar el correo', () async {
      await registrar();

      expect(controller.tomarAviso(), startsWith('Cuenta creada. Revisa'));
      expect(controller.tomarAviso(), isEmpty, reason: 'se entrega una vez');
    });

    test('si no salió, lo dice y explica dónde pedirlo otra vez', () async {
      repository.verificacionEnviada = false;

      await registrar();

      expect(
        controller.tomarAviso(),
        contains('no pudimos enviar el correo de verificación'),
      );
    });
  });

  group('#39 verificación de correo', () {
    Future<void> registrarCuentaNueva() async {
      final ok = await controller.registrar(
        correo: 'nueva@utez.edu.mx',
        contrasena: 'Offer2026!A',
        nombre: 'Nueva',
      );
      expect(ok, isTrue);
      await Future<void>.delayed(Duration.zero);
    }

    test('una cuenta recién registrada queda sin verificar', () async {
      await registrarCuentaNueva();

      expect(controller.usuario?.correoVerificado, isFalse);
    });

    test('reenviar llama al repositorio y menciona el correo', () async {
      await registrarCuentaNueva();

      final mensaje = await controller.reenviarVerificacion();

      expect(repository.llamadasReenvioVerificacion, 1);
      expect(mensaje, 'Te enviamos un nuevo enlace a nueva@utez.edu.mx.');
    });

    test('si aún no verifica, la sesión sigue bloqueada y lo explica',
        () async {
      await registrarCuentaNueva();
      repository.verificadoEnServidor = false;

      final mensaje = await controller.comprobarVerificacion();

      expect(repository.llamadasComprobarVerificacion, 1);
      expect(controller.usuario?.correoVerificado, isFalse);
      expect(mensaje, startsWith('Todavía no vemos tu correo verificado.'));
    });

    test('al verificar, la sesión se desbloquea y avisa a la UI', () async {
      await registrarCuentaNueva();
      repository.verificadoEnServidor = true;
      var avisos = 0;
      controller.addListener(() => avisos++);

      final mensaje = await controller.comprobarVerificacion();

      expect(controller.usuario?.correoVerificado, isTrue);
      expect(controller.usuario?.correo, 'nueva@utez.edu.mx');
      expect(controller.usuario?.id, 'uid-1');
      expect(avisos, 1);
      // Los reportes son privados: se guardan, no se publican (#108).
      expect(
        mensaje,
        'Correo verificado. Ya puedes guardar reportes y alertas.',
      );
    });

    test('un error de Firebase se traduce sin detalles técnicos', () async {
      await registrarCuentaNueva();
      repository.errorSiguiente = const DemasiadosIntentos();

      expect(
        await controller.reenviarVerificacion(),
        'Espera un momento antes de intentar otra vez.',
      );
      expect(
        await controller.comprobarVerificacion(),
        'Espera un momento antes de intentar otra vez.',
      );
    });
  });
}
