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

  Future<void> cerrarSesion();
}
