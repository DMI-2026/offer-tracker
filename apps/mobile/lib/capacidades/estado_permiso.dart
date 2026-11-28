/// Estados que la app debe manejar para cualquier permiso (regla 4.2 del enunciado).
enum EstadoPermiso {
  concedido,
  denegado,
  denegadoPermanentemente,
  noSoportado,
}

extension EstadoPermisoTexto on EstadoPermiso {
  String get texto => switch (this) {
        EstadoPermiso.concedido => 'Concedido',
        EstadoPermiso.denegado => 'Denegado',
        EstadoPermiso.denegadoPermanentemente => 'Denegado permanentemente',
        EstadoPermiso.noSoportado => 'No disponible en este dispositivo',
      };

  bool get puedePedir =>
      this == EstadoPermiso.denegado || this == EstadoPermiso.concedido;
}
