import 'dart:async';
import 'package:cazaofertas/models/auth_failure.dart';
import 'package:cazaofertas/models/usuario.dart';
import 'package:cazaofertas/repositories/auth_repository.dart';
import 'package:cazaofertas/viewmodels/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthRepository implements AuthRepository {
  final _sesionController = StreamController<Usuario?>.broadcast();
  int llamadasRegistrar = 0;
  int llamadasIniciarSesion = 0;
  AuthFailure? falloSimulado;
  Usuario? usuarioSimulado;

  @override
  Stream<Usuario?> get sesion => _sesionController.stream;

  @override
  Future<Usuario?> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    llamadasIniciarSesion++;
    if (falloSimulado != null) throw falloSimulado!;
    return usuarioSimulado ?? Usuario(id: 'u1', correo: correo, nombre: 'Test');
  }

  @override
  Future<Usuario?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async {
    llamadasRegistrar++;
    if (falloSimulado != null) throw falloSimulado!;
    return usuarioSimulado ??
        Usuario(id: 'u1', correo: correo, nombre: nombre);
  }

  @override
  Future<void> cerrarSesion() async {
    _sesionController.add(null);
  }
}

void main() {
  late FakeAuthRepository fakeRepo;
  late AuthViewModel vm;

  setUp(() {
    fakeRepo = FakeAuthRepository();
    vm = AuthViewModel(repository: fakeRepo);
  });

  group('AuthViewModel - Validaciones previas a la red', () {
    test('con nombre de una letra no llama al repositorio', () async {
      final ok = await vm.registrar(
        correo: 'ana@utez.edu.mx',
        contrasena: 'cazaofertas2026',
        nombre: ' A ',
      );

      expect(ok, isFalse);
      expect(vm.usuario, isNull);
      expect(vm.error, 'Escribe tu nombre (mínimo 2 letras).');
      expect(fakeRepo.llamadasRegistrar, 0);
    });

    test('con correo inválido no llama al repositorio', () async {
      final ok = await vm.registrar(
        correo: 'correo-sin-arroba',
        contrasena: 'cazaofertas2026',
        nombre: 'Ana López',
      );

      expect(ok, isFalse);
      expect(vm.error, 'Escribe un correo válido.');
      expect(fakeRepo.llamadasRegistrar, 0);
    });

    test('con contraseña menor a 8 caracteres no llama al repositorio',
        () async {
      final ok = await vm.iniciarSesion(
        correo: 'ana@utez.edu.mx',
        contrasena: '1234567',
      );

      expect(ok, isFalse);
      expect(vm.error, 'La contraseña debe tener al menos 8 caracteres.');
      expect(fakeRepo.llamadasIniciarSesion, 0);
    });
  });

  group('AuthViewModel - Casos exitosos y de error', () {
    test('registro exitoso actualiza el usuario y limpia error', () async {
      final ok = await vm.registrar(
        correo: 'ana@utez.edu.mx',
        contrasena: 'cazaofertas2026',
        nombre: 'Ana López',
      );

      expect(ok, isTrue);
      expect(vm.usuario?.nombre, 'Ana López');
      expect(vm.error, isEmpty);
      expect(fakeRepo.llamadasRegistrar, 1);
    });

    test('error de credenciales inválidas traduce el mensaje correctamente',
        () async {
      fakeRepo.falloSimulado = const CredencialesInvalidas();

      final ok = await vm.iniciarSesion(
        correo: 'ana@utez.edu.mx',
        contrasena: 'incorrecta123',
      );

      expect(ok, isFalse);
      expect(vm.usuario, isNull);
      expect(vm.error, 'Correo o contraseña incorrectos.');
    });

    test('limpiarError limpia la cadena de error', () async {
      fakeRepo.falloSimulado = const DemasiadosIntentos();
      await vm.iniciarSesion(
        correo: 'ana@utez.edu.mx',
        contrasena: 'cazaofertas2026',
      );

      expect(vm.error, isNotEmpty);
      vm.limpiarError();
      expect(vm.error, isEmpty);
    });
  });
}
