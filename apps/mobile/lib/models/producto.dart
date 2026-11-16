enum TipoProducto {
  electronica('electronica'),
  hogar('hogar'),
  alimento('alimento'),
  otro('otro');

  final String json;
  const TipoProducto(this.json);

  static TipoProducto desdeJson(String? valor) =>
      TipoProducto.values.firstWhere(
        (t) => t.json == valor,
        orElse: () => TipoProducto.otro,
      );
}

/// Entidad de dominio Producto para el catálogo en la nube.
class Producto {
  final String id;
  final String nombre;
  final int precioCentavos;
  final bool disponible;
  final String descripcion;
  final TipoProducto tipo;

  const Producto({
    required this.id,
    required this.nombre,
    required this.precioCentavos,
    this.disponible = true,
    this.descripcion = '',
    this.tipo = TipoProducto.electronica,
  });

  factory Producto.fromJson(Map<String, dynamic> json) => Producto(
        id: json['id'] as String? ?? '',
        nombre: json['nombre'] as String? ?? '',
        precioCentavos: (json['precio_centavos'] as num?)?.toInt() ?? 0,
        disponible: json['disponible'] as bool? ?? true,
        descripcion: json['descripcion'] as String? ?? '',
        tipo: TipoProducto.desdeJson(json['tipo'] as String?),
      );

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'precio_centavos': precioCentavos,
        'disponible': disponible,
        'descripcion': descripcion,
        'tipo': tipo.json,
      };
}
