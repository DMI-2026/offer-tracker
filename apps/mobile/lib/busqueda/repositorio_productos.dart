import 'dart:convert';

import 'package:http/http.dart' as http;

class Oferta {
  const Oferta(
    this.tienda,
    this.precioCentavos,
    this.moneda,
    this.actualizadoEn, [
    this.img = '',
  ]);

  final String tienda;
  final int precioCentavos;
  final String moneda;
  final DateTime actualizadoEn;
  final String img;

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
      return Oferta(tienda, precio, moneda, DateTime.parse(fecha), imagen);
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
      return ofertas.map(Oferta.desdeJson).toList()
        ..sort((a, b) => a.precioCentavos.compareTo(b.precioCentavos));
    }
    throw const FormatException('Respuesta inválida');
  }
}
