class FavoritoGuardado {
  const FavoritoGuardado({
    required this.id,
    required this.uid,
    required this.producto,
    required this.tienda,
    required this.precioCentavos,
    required this.moneda,
    required this.creado,
  });

  final String id;
  final String uid;
  final String producto;
  final String tienda;
  final int precioCentavos;
  final String moneda;
  final String creado;

  static String clave({required String producto, required String tienda}) =>
      '${producto.trim().toLowerCase()}|${tienda.trim().toLowerCase()}';

  String get claveOferta => clave(producto: producto, tienda: tienda);

  Map<String, Object?> aMapa() => {
        'uid': uid,
        'producto': producto,
        'tienda': tienda,
        'precio_centavos': precioCentavos,
        'moneda': moneda,
        'creado': creado,
      };

  factory FavoritoGuardado.desdeMapa(String id, Map<String, Object?> mapa) {
    return FavoritoGuardado(
      id: id,
      uid: mapa['uid'] as String? ?? '',
      producto: mapa['producto'] as String? ?? '',
      tienda: mapa['tienda'] as String? ?? '',
      precioCentavos: (mapa['precio_centavos'] as num?)?.toInt() ?? 0,
      moneda: mapa['moneda'] as String? ?? 'MXN',
      creado: mapa['creado'] as String? ?? '',
    );
  }
}
