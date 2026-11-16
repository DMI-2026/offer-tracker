import '../models/usuario.dart';

/// Contrato del repositorio de autenticación.
/// La UI y los ViewModels dependen únicamente de esta interfaz.
abstract interface class AuthRepository {
  /// Emite el usuario actual cuando cambia el estado de autenticación.
  Stream<Usuario?> get sesion;

  /// Inicia sesión con correo y contraseña.
  Future<Usuario?> iniciarSesion({
    required String correo,
    required String contrasena,
  });

  /// Registra una cuenta nueva con correo, contraseña y nombre.
  Future<Usuario?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  });

  /// Cierra la sesión activa.
  Future<void> cerrarSesion();
}
