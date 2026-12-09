// Sesión y validación para la interfaz CazaApp, respaldadas por AuthRepository
// (SDK nativo FirebaseAuth + flutter_secure_storage en ejecución, S1 y C-08).

import 'dart:async';

import '../core/validacion.dart';
import '../sesion/auth_failure.dart';
import '../sesion/auth_repository.dart';
import '../sesion/usuario_sesion.dart';

abstract final class Auth {
  /// 0..4, barra visual de fortaleza en el registro.
  static int fuerza(String valor) {
    if (valor.isEmpty) return 0;
    var nivel = 0;
    if (valor.length >= LimitesApp.contrasenaMin) nivel++;
    if (RegExp(r'[a-z]').hasMatch(valor) && RegExp(r'[A-Z]').hasMatch(valor)) {
      nivel++;
    }
    if (RegExp(r'\d').hasMatch(valor)) nivel++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(valor)) nivel++;
    return nivel.clamp(0, 4);
  }

  /// Misma validación compartida de la app, la web y la API (C-12).
  static ({String campo, String mensaje})? validarRegistro(
    String nombre,
    String correo,
    String pass,
    String pass2,
  ) {
    final errorNombre = Validadores.nombre(nombre);
    if (errorNombre != null) return (campo: 'nombre', mensaje: errorNombre);
    final errorCorreo = Validadores.correo(correo);
    if (errorCorreo != null) return (campo: 'correo', mensaje: errorCorreo);
    final errorPass = Validadores.contrasena(pass, correo: correo);
    if (errorPass != null) return (campo: 'pass', mensaje: errorPass);
    if (pass != pass2) {
      return (campo: 'pass2', mensaje: 'Las contraseñas no coinciden.');
    }
    return null;
  }

  /// Traduce fallas de dominio a mensajes claros sin revelar cuentas (C-08).
  static String mensajeDeFalla(Object error) {
    if (error is AuthFailure) {
      return switch (error) {
        CredencialesInvalidas() => 'Correo o contraseña incorrectos.',
        CorreoInvalido() => 'Escribe un correo válido.',
        CorreoYaRegistrado() => 'Ese correo ya tiene una cuenta.',
        ContrasenaDebil() =>
          'La contraseña no cumple los requisitos de seguridad.',
        DemasiadosIntentos() =>
          'Demasiados intentos. Espera un momento y vuelve a probar.',
        SinConexionAuth() =>
          'Sin conexión. Revisa tu red e inténtalo de nuevo.',
        AuthDesconocida() =>
          'No se pudo completar la operación. Inténtalo otra vez.',
      };
    }
    return 'No se pudo completar la operación. Inténtalo otra vez.';
  }
}

/// Respaldo en memoria solo para pruebas de widget que montan `const CazaApp()`
/// sin inicializar Firebase.
class AuthRepositorioMemoria implements AuthRepository {
  AuthRepositorioMemoria({UsuarioSesion? inicial}) : _actual = inicial;

  final _controlador = StreamController<UsuarioSesion?>.broadcast();
  UsuarioSesion? _actual;

  @override
  Stream<UsuarioSesion?> get sesion async* {
    yield _actual;
    yield* _controlador.stream;
  }

  void _emitir(UsuarioSesion? usuario) {
    _actual = usuario;
    if (!_controlador.isClosed) _controlador.add(usuario);
  }

  @override
  Future<UsuarioSesion?> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    final usuario = UsuarioSesion(
      id: 'mem-uid',
      correo: correo.trim(),
      nombre: _actual?.nombre ?? '',
      correoVerificado: _actual?.correoVerificado ?? true,
    );
    _emitir(usuario);
    return usuario;
  }

  @override
  Future<UsuarioSesion?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async {
    final usuario = UsuarioSesion(
      id: 'mem-uid',
      correo: correo.trim(),
      nombre: nombre.trim(),
      correoVerificado: false,
    );
    _emitir(usuario);
    return usuario;
  }

  @override
  Future<void> recuperarContrasena({required String correo}) async {}

  @override
  Future<void> reenviarVerificacion() async {}

  @override
  Future<bool> comprobarVerificacion() async =>
      _actual?.correoVerificado ?? false;

  @override
  Future<void> cerrarSesion() async => _emitir(null);
}
