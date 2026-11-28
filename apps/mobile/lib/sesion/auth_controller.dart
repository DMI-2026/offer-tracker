import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_failure.dart';
import 'auth_repository.dart';
import 'usuario_sesion.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository) {
    _suscripcion = _repository.sesion.listen((usuario) {
      _usuario = usuario;
      _inicializando = false;
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  late final StreamSubscription<UsuarioSesion?> _suscripcion;
  UsuarioSesion? _usuario;
  bool _inicializando = true;
  bool _cargando = false;
  String _error = '';

  UsuarioSesion? get usuario => _usuario;
  bool get inicializando => _inicializando;
  bool get cargando => _cargando;
  String get error => _error;

  static final _formatoCorreo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? validarCorreo(String correo) =>
      _formatoCorreo.hasMatch(correo.trim())
          ? null
          : 'Escribe un correo válido.';

  static String? validarContrasena(String contrasena) => contrasena.length >= 8
      ? null
      : 'La contraseña debe tener al menos 8 caracteres.';

  static String? validarNombre(String nombre) =>
      nombre.trim().length >= 2 ? null : 'Escribe tu nombre (mínimo 2 letras).';

  Future<bool> iniciarSesion({
    required String correo,
    required String contrasena,
  }) =>
      _ejecutar(
        [validarCorreo(correo), validarContrasena(contrasena)],
        () => _repository.iniciarSesion(
          correo: correo.trim(),
          contrasena: contrasena,
        ),
      );

  Future<bool> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) =>
      _ejecutar(
        [
          validarNombre(nombre),
          validarCorreo(correo),
          validarContrasena(contrasena),
        ],
        () => _repository.registrar(
          correo: correo.trim(),
          contrasena: contrasena,
          nombre: nombre.trim(),
        ),
      );

  Future<bool> recuperarContrasena(String correo) => _ejecutar(
        [validarCorreo(correo)],
        () => _repository.recuperarContrasena(correo: correo.trim()),
      );

  Future<bool> _ejecutar(
    List<String?> validaciones,
    Future<Object?> Function() accion,
  ) async {
    final invalido = validaciones.whereType<String>().firstOrNull;
    if (invalido != null) {
      _error = invalido;
      notifyListeners();
      return false;
    }
    _cargando = true;
    _error = '';
    notifyListeners();
    try {
      await accion();
      return true;
    } on AuthFailure catch (falla) {
      _error = _mensaje(falla);
      return false;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  String _mensaje(AuthFailure falla) => switch (falla) {
        CredencialesInvalidas() => 'Correo o contraseña incorrectos.',
        CorreoYaRegistrado() => 'Ese correo ya está registrado.',
        ContrasenaDebil() => 'La contraseña no cumple los requisitos.',
        DemasiadosIntentos() => 'Espera un momento antes de intentar otra vez.',
        SinConexionAuth() => 'Revisa tu conexión e intenta de nuevo.',
        AuthDesconocida() => 'No pudimos completar la operación.',
      };

  void limpiarError() {
    _error = '';
    notifyListeners();
  }

  Future<void> cerrarSesion() => _repository.cerrarSesion();

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
