// Ofertas del diseño de la web: se bajan de lo que publica el cron y el asset
// empaquetado solo es el respaldo. Sin red real: la descarga es un doble.

import 'dart:convert';

import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/web/app.dart';
import 'package:cazaofertas/web/datos.dart';
import 'package:cazaofertas/web/sesion.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _paquete(List<Map<String, Object?>> ofertas) => jsonEncode(
    {'actualizadoEn': '2026-12-09T21:00:00.000Z', 'ofertas': ofertas});

Map<String, Object?> _oferta(String id, String titulo, {int precio = 12300}) =>
    {
      'id': 'po-$id',
      'clave': id,
      'titulo': titulo,
      'tienda': 'Amazon',
      'precioCentavos': precio,
      'moneda': 'MXN',
      'imagen': '',
      'enlace': 'https://www.promodescuentos.com/ofertas/x-$id',
      'categoria': 'Tecnología',
      'fecha': DateTime.now().toUtc().toIso8601String(),
    };

Future<void> _abrir(
  WidgetTester tester,
  Future<String?> Function(Uri url) descargar,
) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final db = FakeFirebaseFirestore();
  await tester.pumpWidget(
    CazaApp(
      authRepository: AuthRepositorioMemoria(),
      repositorioFavoritos: FirestoreFavoritosRepository(firestore: db),
      repositorioAlertas: FirestoreAlertasRepository(firestore: db),
      descargarOfertas: descargar,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('las ofertas salen del archivo que publica el cron (https)', () {
    expect(CazaEstado.urlOfertas, startsWith('https://'));
    expect(CazaEstado.urlOfertas, endsWith('/datos/ofertas.json'));
    expect(CazaEstado.urlHistorial, endsWith('/datos/historial.json'));
  });

  test('solo se descargan enlaces https', () async {
    expect(await descargarTextoHttps(Uri.parse('http://ejemplo.mx/a.json')),
        isNull);
  });

  testWidgets('muestra las ofertas descargadas en lugar de las empaquetadas',
      (tester) async {
    final pedidos = <Uri>[];
    await _abrir(tester, (url) async {
      pedidos.add(url);
      if (url.toString() == CazaEstado.urlOfertas) {
        return _paquete([_oferta('777', 'Oferta publicada hoy en vivo')]);
      }
      return null;
    });

    expect(find.text('Oferta publicada hoy en vivo'), findsOneWidget);
    expect(pedidos.map((u) => u.toString()), contains(CazaEstado.urlOfertas));
  });

  testWidgets('sin red se queda con las ofertas empaquetadas', (tester) async {
    await _abrir(tester, (url) async => null);

    expect(find.text('Oferta publicada hoy en vivo'), findsNothing);
    expect(find.byType(Image), findsWidgets);
    expect(find.textContaining('ofertas'), findsWidgets);
  });

  testWidgets('un JSON inválido o una lista vacía no borra lo que había',
      (tester) async {
    await _abrir(tester, (url) async {
      return url.toString() == CazaEstado.urlOfertas
          ? '{"ofertas": []}'
          : 'no es json';
    });

    expect(find.text('Oferta publicada hoy en vivo'), findsNothing);
    expect(find.byType(CazaApp), findsOneWidget);
  });

  testWidgets('una oferta mal formada no tira a las demás', (tester) async {
    await _abrir(tester, (url) async {
      if (url.toString() != CazaEstado.urlOfertas) return null;
      return jsonEncode({
        'ofertas': [
          {'id': 'po-1', 'titulo': 'Sin precio', 'tienda': 'Amazon'},
          'no es un mapa',
          _oferta('2', 'Oferta válida entre basura'),
        ],
      });
    });

    expect(find.text('Oferta válida entre basura'), findsOneWidget);
    expect(find.text('Sin precio'), findsNothing);
  });
}
