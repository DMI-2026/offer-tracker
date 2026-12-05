import 'usuario_sesion.dart';

abstract interface class AuthRepository {
  Stream<UsuarioSesion?> get sesion;

  Future<UsuarioSesion?> iniciarSesion({
    required String correo,
    required String contrasena,
  });

  Future<UsuarioSesion?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  });

  /// F1: envía el correo de recuperación sin revelar si la cuenta existe.
  Future<void> recuperarContrasena({required String correo});

  /// #39: vuelve a enviar el enlace de verificación al correo de la sesión.
  Future<void> reenviarVerificacion();

  /// #39: recarga el usuario y, si ya verificó su correo, renueva el token
  /// para que las reglas reciban `email_verified == true`.
  Future<bool> comprobarVerificacion();

  Future<void> cerrarSesion();
}
