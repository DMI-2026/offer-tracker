class UsuarioSesion {
  const UsuarioSesion({
    required this.id,
    required this.correo,
    required this.nombre,
    required this.correoVerificado,
  });

  final String id;
  final String correo;
  final String nombre;

  /// #39: las reglas exigen correo verificado para crear o editar reportes y
  /// subir fotos. La UI lo usa para explicar por qué todavía no se puede.
  final bool correoVerificado;

  UsuarioSesion conCorreoVerificado(bool verificado) => UsuarioSesion(
        id: id,
        correo: correo,
        nombre: nombre,
        correoVerificado: verificado,
      );
}
