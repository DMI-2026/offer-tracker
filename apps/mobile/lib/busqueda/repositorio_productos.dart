import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/validacion.dart';

/// Por qué falló una búsqueda, para que la pantalla no diga «revisa tu
/// conexión» cuando el problema es del servidor.
enum TipoFalloBusqueda {
  /// Sin red, conexión cortada o tiempo agotado.
  sinRed,

  /// La API respondió 503 `SIN_DATOS`: todavía no tiene precios que mostrar.
  sinDatos,

  /// Cualquier otro error del servidor.
  otro,
}

class FalloBusqueda implements Exception {
  const FalloBusqueda(this.tipo);

  final TipoFalloBusqueda tipo;

  @override
  String toString() => 'FalloBusqueda(${tipo.name})';
}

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

  /// Nombre del producto para guardarlo (favorito o reporte); si la API no lo
  /// mandó, el término que buscó el usuario.
  String productoO(String termino) {
    final nombre = this.nombre.trim();
    return Validadores.recortar(
      nombre.isEmpty ? termino : nombre,
      LimitesApp.productoMax,
    );
  }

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
    final http.Response respuesta;
    try {
      respuesta = await get(uri).timeout(const Duration(seconds: 8));
    } on SocketException {
      throw const FalloBusqueda(TipoFalloBusqueda.sinRed);
    } on http.ClientException {
      throw const FalloBusqueda(TipoFalloBusqueda.sinRed);
    } on TimeoutException {
      throw const FalloBusqueda(TipoFalloBusqueda.sinRed);
    }
    if (respuesta.statusCode != 200) {
      throw FalloBusqueda(
        respuesta.statusCode == 503 && _codigoDe(respuesta) == 'SIN_DATOS'
            ? TipoFalloBusqueda.sinDatos
            : TipoFalloBusqueda.otro,
      );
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

  /// `codigo` del cuerpo de error de la API, o null si no es JSON.
  static String? _codigoDe(http.Response respuesta) {
    try {
      final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
      return datos is Map && datos['codigo'] is String
          ? datos['codigo'] as String
          : null;
    } on FormatException {
      return null;
    }
  }
}
