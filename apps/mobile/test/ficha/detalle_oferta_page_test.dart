import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/servicio_cercania.dart';
import 'package:cazaofertas/capacidades/servicio_ubicacion.dart';
import 'package:cazaofertas/ficha/detalle_oferta_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _UbicacionFija implements ServicioUbicacion {
  @override
  Future<PosicionAproximada?> obtener() async =>
      const PosicionAproximada(latitud: 19.70, longitud: -101.18);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final ofertas = [
    Oferta('Amazon', 49900, 'MXN', DateTime(2026, 11, 28)),
    Oferta('Mercado Libre', 45000, 'MXN', DateTime(2026, 11, 28)),
    Oferta('Liverpool', 52000, 'MXN', DateTime(2026, 11, 28)),
  ];

  Future<void> abrir(
    WidgetTester tester, {
    List<int>? historial,
    ServicioCercania? cercania,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DetalleOfertaPage(
          oferta: ofertas.first,
          ofertas: ofertas,
          historial: historial,
          cercania: cercania,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('la ficha muestra comparativa y acción de reportar', (
    tester,
  ) async {
    await abrir(tester);

    expect(find.text('Comparación entre tiendas'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('detalle-reportar')),
      200,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detalle-reportar')), findsOneWidget);
  });

  testWidgets('sin historial real no inventa una gráfica ni una bajada', (
    tester,
  ) async {
    await abrir(tester);

    expect(find.text('Historial de precios'), findsOneWidget);
    expect(
      find.text('Todavía no tenemos historial de precios de esta oferta.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('detalle-grafico')), findsNothing);
    expect(find.textContaining('bajó'), findsNothing);
    expect(find.textContaining('30 días'), findsNothing);
  });

  testWidgets('con historial real dibuja la gráfica y resume mínimo y máximo', (
    tester,
  ) async {
    await abrir(tester, historial: [52000, 47000, 49900]);

    expect(find.byKey(const Key('detalle-grafico')), findsOneWidget);
    expect(
      find.text('Mínimo 470.00 MXN y máximo 520.00 MXN en 3 registros.'),
      findsOneWidget,
    );
  });

  testWidgets('el orden por cercanía aclara que las ubicaciones son de ejemplo',
      (tester) async {
    await abrir(
      tester,
      cercania: ServicioCercania(ubicacion: _UbicacionFija()),
    );

    expect(find.byKey(const Key('detalle-cercania')), findsOneWidget);
    expect(
      find.textContaining('ubicaciones de las tiendas son de ejemplo'),
      findsOneWidget,
    );
  });
}
