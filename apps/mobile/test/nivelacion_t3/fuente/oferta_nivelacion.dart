// IA: Modelo propuesto con ChatGPT y adaptado al dominio de Cazaofertas.
class OfertaNivelacion {
  const OfertaNivelacion({
    required this.producto,
    required this.tienda,
    required this.precioCentavos,
  });

  final String producto;
  final String tienda;
  final int precioCentavos;

  String get precio => '\$${(precioCentavos / 100).toStringAsFixed(2)} MXN';
}
