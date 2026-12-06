import 'dart:convert';

import 'package:http/http.dart' as http;

class Oferta {
  const Oferta(
    this.tienda,
    this.precioCentavos,
    this.moneda,
    this.actualizadoEn, [
    this.img = '',
    this.nombre = '',
    this.ejemplo = false,
  ]);

  final String tienda;
  final int precioCentavos;
  final String moneda;
  final DateTime actualizadoEn;
  final String img;

  /// Producto de la oferta. Una búsqueda puede traer productos distintos, así
  /// que la tarjeta lo muestra para no compararlos como si fueran el mismo.
  final String nombre;

  /// La API respondió con su catálogo de ejemplo (sin proveedor real).
  final bool ejemplo;

  Oferta comoEjemplo() =>
      Oferta(tienda, precioCentavos, moneda, actualizadoEn, img, nombre, true);

  factory Oferta.desdeJson(Object? json) {
    if (json
        case {
          'tienda': final String tienda,
          'precioCentavos': final int precio,
          'moneda': final String moneda,
          'actualizadoEn': final String fecha,
        }
        when tienda.trim().isNotEmpty &&
            precio >= 0 &&
            moneda.trim().isNotEmpty) {
      final imagen = switch (json) {
        {'img': final String valor} => valor,
        _ => '',
      };
      final nombre = switch (json) {
        {'nombre': final String valor} => valor.trim(),
        _ => '',
      };
      return Oferta(
        tienda,
        precio,
        moneda,
        DateTime.parse(fecha),
        imagen,
        nombre,
      );
    }
    throw const FormatException('Oferta inválida');
  }
}

abstract interface class RepositorioProductos {
  Future<List<Oferta>> buscar(String consulta);
}

class RepositorioProductosHttp implements RepositorioProductos {
  RepositorioProductosHttp(this.base, {this.get = http.get});

  final Uri base;
  final Future<http.Response> Function(Uri, {Map<String, String>? headers}) get;

  @override
  Future<List<Oferta>> buscar(String consulta) async {
    final uri = base
        .resolve('api/productos')
        .replace(queryParameters: {'q': consulta.trim()});
    final respuesta = await get(uri).timeout(const Duration(seconds: 8));
    if (respuesta.statusCode != 200) {
      throw const FormatException('Búsqueda no disponible');
    }
    final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
    if (datos case {'ofertas': final List<dynamic> ofertas}) {
      final ejemplo = datos['fuente'] == 'catalogo-simulado';
      return ofertas
          .map(Oferta.desdeJson)
          .map((oferta) => ejemplo ? oferta.comoEjemplo() : oferta)
          .toList()
        ..sort((a, b) => a.precioCentavos.compareTo(b.precioCentavos));
    }
    throw const FormatException('Respuesta inválida');
  }
}
