import 'dart:math' as math;

import '../capacidades/servicio_ubicacion.dart';
import 'repositorio_productos.dart';

/// Ordena tiendas por cercanía usando la ubicación en primer plano (P2).
/// Las coordenadas son de ejemplo (varias tiendas solo venden en línea): la
/// ficha lo aclara junto al botón hasta tener sucursales reales.
class ServicioCercania {
  ServicioCercania({required this.ubicacion});

  final ServicioUbicacion ubicacion;

  static const _tiendas = <String, (double, double)>{
    'Amazon': (19.70, -101.18),
    'Mercado Libre': (19.69, -101.21),
    'Liverpool': (19.72, -101.16),
    'Walmart': (19.68, -101.20),
    'Sears': (19.71, -101.15),
    'Coppel': (19.67, -101.22),
  };

  double _distancia(double lat1, double lon1, double lat2, double lon2) {
    final dx = lat1 - lat2;
    final dy = lon1 - lon2;
    return math.sqrt(dx * dx + dy * dy);
  }

  Future<List<Oferta>> ordenar(List<Oferta> ofertas) async {
    final posicion = await ubicacion.obtener();
    if (posicion == null) return List.of(ofertas);
    final copia = List<Oferta>.of(ofertas);
    copia.sort((a, b) {
      final ca = _tiendas[a.tienda] ?? (99.0, 99.0);
      final cb = _tiendas[b.tienda] ?? (99.0, 99.0);
      final da = _distancia(posicion.latitud, posicion.longitud, ca.$1, ca.$2);
      final db = _distancia(posicion.latitud, posicion.longitud, cb.$1, cb.$2);
      return da.compareTo(db);
    });
    return copia;
  }
}
