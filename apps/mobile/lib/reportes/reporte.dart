class Reporte {
  const Reporte({
    required this.id,
    required this.uid,
    required this.producto,
    required this.tienda,
    required this.precioCentavos,
    required this.descripcion,
    required this.zona,
    required this.creado,
    this.latitud,
    this.longitud,
    this.fotoUrl = '',
  });

  final String id;
  final String uid;
  final String producto;
  final String tienda;
  final int precioCentavos;
  final String descripcion;
  final String zona;
  final String creado;
  final double? latitud;
  final double? longitud;
  final String fotoUrl;

  Map<String, Object?> aMapa() => {
        'uid': uid,
        'producto': producto,
        'tienda': tienda,
        'precio_centavos': precioCentavos,
        'descripcion': descripcion,
        'zona': zona,
        'latitud': latitud,
        'longitud': longitud,
        'foto_url': fotoUrl,
        'creado': creado,
      };

  factory Reporte.desdeMapa(String id, Map<String, Object?> mapa) {
    return Reporte(
      id: id,
      uid: mapa['uid'] as String? ?? '',
      producto: mapa['producto'] as String? ?? '',
      tienda: mapa['tienda'] as String? ?? '',
      precioCentavos: (mapa['precio_centavos'] as num?)?.toInt() ?? 0,
      descripcion: mapa['descripcion'] as String? ?? '',
      zona: mapa['zona'] as String? ?? '',
      creado: mapa['creado'] as String? ?? '',
      latitud: (mapa['latitud'] as num?)?.toDouble(),
      longitud: (mapa['longitud'] as num?)?.toDouble(),
      fotoUrl: mapa['foto_url'] as String? ?? '',
    );
  }

  Reporte copiarCon({
    String? producto,
    String? tienda,
    int? precioCentavos,
    String? descripcion,
    String? zona,
    double? latitud,
    double? longitud,
    String? fotoUrl,
  }) {
    return Reporte(
      id: id,
      uid: uid,
      producto: producto ?? this.producto,
      tienda: tienda ?? this.tienda,
      precioCentavos: precioCentavos ?? this.precioCentavos,
      descripcion: descripcion ?? this.descripcion,
      zona: zona ?? this.zona,
      creado: creado,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      fotoUrl: fotoUrl ?? this.fotoUrl,
    );
  }
}
