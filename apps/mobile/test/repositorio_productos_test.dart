import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  final base = Uri.parse('https://api.example/');
  test('codifica la consulta y conserva moneda, centavos y fecha', () async {
    final repo = RepositorioProductosHttp(
      base,
      get: (uri, {headers}) async {
        expect(uri.path, '/api/productos');
        expect(uri.queryParameters['q'], 'audífonos & más');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'ofertas': [
                {
                  'tienda': 'Tienda A',
                  'precioCentavos': 49901,
                  'moneda': 'MXN',
                  'actualizadoEn': '2026-11-11T12:00:00Z',
                  'img': 'https://images.example/oferta.jpg',
                },
              ],
            }),
          ),
          200,
        );
      },
    );
    final oferta = (await repo.buscar(' audífonos & más ')).single;
    expect(oferta.tienda, 'Tienda A');
    expect(oferta.precioCentavos, 49901);
    expect(oferta.moneda, 'MXN');
    expect(oferta.actualizadoEn, DateTime.utc(2026, 11, 11, 12));
    expect(oferta.img, 'https://images.example/oferta.jpg');
  });

  test('conserva el nombre del producto y marca el catálogo de ejemplo',
      () async {
    Future<Oferta> buscarCon(String fuente) async {
      final repo = RepositorioProductosHttp(
        base,
        get: (uri, {headers}) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'fuente': fuente,
              'ofertas': [
                {
                  'nombre': 'Audífonos Sony WH-1000XM5',
                  'tienda': 'Amazon',
                  'precioCentavos': 599900,
                  'moneda': 'MXN',
                  'actualizadoEn': '2026-11-11T12:00:00Z',
                },
              ],
            }),
          ),
          200,
        ),
      );
      return (await repo.buscar('audífonos')).single;
    }

    final simulada = await buscarCon('catalogo-simulado');
    expect(simulada.nombre, 'Audífonos Sony WH-1000XM5');
    expect(simulada.ejemplo, isTrue);
    expect((await buscarCon('promodescuentos')).ejemplo, isFalse);
  });

  group('clasifica los fallos para que la pantalla los distinga', () {
    Future<TipoFalloBusqueda?> tipoDe(
      Future<http.Response> Function() responder,
    ) async {
      final repo = RepositorioProductosHttp(
        base,
        get: (uri, {headers}) => responder(),
      );
      try {
        await repo.buscar('audífonos');
        return null;
      } on FalloBusqueda catch (fallo) {
        return fallo.tipo;
      }
    }

    test('sin red, red caída o tiempo agotado → sinRed', () async {
      expect(
        await tipoDe(() async => throw const SocketException('sin red')),
        TipoFalloBusqueda.sinRed,
      );
      expect(
        await tipoDe(() async => throw http.ClientException('cortada')),
        TipoFalloBusqueda.sinRed,
      );
      expect(
        await tipoDe(() async => throw TimeoutException('lento')),
        TipoFalloBusqueda.sinRed,
      );
    });

    test('503 SIN_DATOS → sinDatos; otro error del servidor → otro', () async {
      expect(
        await tipoDe(
          () async => http.Response(
            '{"error":"Sin datos.","codigo":"SIN_DATOS"}',
            503,
          ),
        ),
        TipoFalloBusqueda.sinDatos,
      );
      expect(
        await tipoDe(() async => http.Response('{}', 503)),
        TipoFalloBusqueda.otro,
      );
      expect(
        await tipoDe(() async => http.Response('no json', 500)),
        TipoFalloBusqueda.otro,
      );
    });
  });

  test('rechaza un error HTTP y una oferta incompleta', () async {
    for (final (respuesta, esperado) in [
      (http.Response('{}', 503), throwsA(isA<FalloBusqueda>())),
      (http.Response('{"ofertas":[{}]}', 200), throwsFormatException),
    ]) {
      final repo = RepositorioProductosHttp(
        base,
        get: (uri, {headers}) async => respuesta,
      );
      await expectLater(repo.buscar('audífonos'), esperado);
    }
  });
}
