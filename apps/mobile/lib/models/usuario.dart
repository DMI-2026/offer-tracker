/// Representa a un usuario autenticado en la aplicación.
class Usuario {
  final String id;
  final String correo;
  final String nombre;

  const Usuario({
    required this.id,
    required this.correo,
    required this.nombre,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Usuario &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          correo == other.correo &&
          nombre == other.nombre;

  @override
  int get hashCode => id.hashCode ^ correo.hashCode ^ nombre.hashCode;

  @override
  String toString() => 'Usuario(id: $id, correo: $correo, nombre: $nombre)';
}
