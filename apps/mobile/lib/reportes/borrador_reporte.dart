import '../busqueda/repositorio_productos.dart';
import '../core/validacion.dart';

/// Datos con los que «Reportar esta oferta» abre el formulario de Reportes.
class BorradorReporte {
  const BorradorReporte({
    required this.producto,
    required this.tienda,
    required this.precioCentavos,
  });

  /// Producto de la oferta (o el término buscado si no trae nombre), tienda y
  /// precio, recortados a los límites del formulario.
  factory BorradorReporte.desdeOferta(Oferta oferta,
          {required String termino}) =>
      BorradorReporte(
        producto: oferta.productoO(termino),
        tienda: Validadores.recortar(oferta.tienda, LimitesApp.tiendaMax),
        precioCentavos: oferta.precioCentavos,
      );

  final String producto;
  final String tienda;
  final int precioCentavos;

  /// Precio en pesos como lo acepta el campo («499.50»).
  String get precioTexto => (precioCentavos / 100).toStringAsFixed(2);
}
