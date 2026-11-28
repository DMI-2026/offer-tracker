class OfertaNube {
  const OfertaNube({
    required this.id,
    required this.producto,
    required this.tienda,
    required this.precioCentavos,
    required this.moneda,
    required this.activa,
  });

  final String id;
  final String producto;
  final String tienda;
  final int precioCentavos;
  final String moneda;
  final bool activa;

  factory OfertaNube.desdeMapa(String id, Map<String, Object?> mapa) {
    return OfertaNube(
      id: id,
      producto: mapa['producto'] as String,
      tienda: mapa['tienda'] as String,
      precioCentavos: mapa['precio_centavos'] as int,
      moneda: mapa['moneda'] as String,
      activa: mapa['activa'] as bool,
    );
  }

  Map<String, Object?> aMapa() => {
        'producto': producto,
        'tienda': tienda,
        'precio_centavos': precioCentavos,
        'moneda': moneda,
        'activa': activa,
      };
}
