import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/auth_failure.dart';
import '../models/usuario.dart';
import '../repositories/auth_repository.dart';

/// ViewModel que maneja el estado de la sesión, validaciones previas
/// a la red y mapeo amigable de errores para la UI.
class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;
  StreamSubscription<Usuario?>? _subSesion;

  Usuario? _usuario;
  bool _cargando = false;
  String _error = '';

  AuthViewModel({required AuthRepository repository})
      : _repository = repository {
    _subSesion = _repository.sesion.listen((u) {
      _usuario = u;
      notifyListeners();
    });
  }

  Usuario? get usuario => _usuario;
  bool get cargando => _cargando;
  String get error => _error;

  static final _formatoCorreo =
      RegExp(r'^[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+$');

  static String? validarCorreo(String correo) =>
      _formatoCorreo.hasMatch(correo.trim())
          ? null
          : 'Escribe un correo válido.';

  static String? validarContrasena(String contrasena) => contrasena.length >= 8
      ? null
      : 'La contraseña debe tener al menos 8 caracteres.';

  static String? validarNombre(String nombre) =>
      nombre.trim().length >= 2 ? null : 'Escribe tu nombre (mínimo 2 letras).';

  String _mensaje(AuthFailure failure) => switch (failure) {
        CredencialesInvalidas() => 'Correo o contraseña incorrectos.',
        CorreoYaRegistrado() => 'Este correo ya tiene una cuenta registrada.',
        ContrasenaDebil() => 'La contraseña es muy débil.',
        DemasiadosIntentos() =>
          'Demasiados intentos fallidos. Intenta más tarde.',
        SinConexion() => 'Revisa tu conexión a internet e intenta de nuevo.',
        OperacionNoPermitida() => 'Operación no permitida.',
        AuthDesconocida() => 'Ocurrió un error inesperado al autenticar.',
      };

  /// Valida antes de llamar al repositorio: un dato mal escrito no gasta red.
  Future<bool> _ejecutar(
    List<String?> validaciones,
    Future<Object?> Function() accion,
  ) async {
    final invalido = validaciones.firstWhere(
      (m) => m != null,
      orElse: () => null,
    );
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
    } on AuthFailure catch (e) {
      _error = _mensaje(e);
      return false;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    return await _ejecutar(
      [
        validarCorreo(correo),
        validarContrasena(contrasena),
      ],
      () async {
        _usuario = await _repository.iniciarSesion(
          correo: correo.trim(),
          contrasena: contrasena,
        );
        return null;
      },
    );
  }

  Future<bool> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async {
    return await _ejecutar(
      [
        validarNombre(nombre),
        validarCorreo(correo),
        validarContrasena(contrasena),
      ],
      () async {
        _usuario = await _repository.registrar(
          correo: correo.trim(),
          contrasena: contrasena,
          nombre: nombre.trim(),
        );
        return null;
      },
    );
  }

  Future<void> cerrarSesion() async {
    _cargando = true;
    notifyListeners();
    try {
      await _repository.cerrarSesion();
      _usuario = null;
      _error = '';
    } catch (_) {
      _error = 'No se pudo cerrar sesión.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  void limpiarError() {
    if (_error.isNotEmpty) {
      _error = '';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subSesion?.cancel();
    super.dispose();
  }
}
