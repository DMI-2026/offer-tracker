import 'dart:async';

import 'package:cazaofertas/busqueda/busqueda_page.dart';
import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/servicio_voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repositorio implements RepositorioProductos {
  _Repositorio(this.responder);

  final Future<List<Oferta>> Function(String) responder;

  @override
  Future<List<Oferta>> buscar(String consulta) => responder(consulta);
}

/// Voz que se queda escuchando hasta que la prueba entrega el texto.
class _VozControlada implements ServicioVoz {
  _VozControlada({this.hayServicio = true});

  final bool hayServicio;
  final texto = Completer<String?>();
  int escuchas = 0;

  @override
  Future<bool> disponible() async => hayServicio;

  @override
  Future<String?> escuchar() {
    escuchas++;
    return texto.future;
  }
}

void main() {
  Future<void> montar(
    WidgetTester tester, {
    RepositorioProductos? repositorio,
    ServicioVoz? voz,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BusquedaPage(
          repositorio: repositorio ?? _Repositorio((_) async => const []),
          servicioVoz: voz,
        ),
      ),
    );
    await tester.pump();
  }

  group('#108 búsqueda por voz', () {
    testWidgets('muestra «Escuchando…» mientras escucha y luego busca',
        (tester) async {
      final consultas = <String>[];
      final voz = _VozControlada();
      await montar(
        tester,
        voz: voz,
        repositorio: _Repositorio((consulta) async {
          consultas.add(consulta);
          return [Oferta('Tienda A', 45000, 'MXN', DateTime(2026, 12))];
        }),
      );

      await tester.tap(find.byKey(const Key('buscar-voz')));
      await tester.pump();
      expect(find.text('Escuchando…'), findsOneWidget);

      voz.texto.complete('audífonos');
      await tester.pumpAndSettle();

      expect(find.text('Escuchando…'), findsNothing);
      expect(consultas, ['audífonos']);
      expect(find.text('Tienda A'), findsOneWidget);
    });

    testWidgets('si el teléfono no tiene reconocimiento de voz lo explica',
        (tester) async {
      final voz = _VozControlada(hayServicio: false);
      await montar(tester, voz: voz);

      await tester.tap(find.byKey(const Key('buscar-voz')));
      await tester.pump();

      expect(
        find.text('La búsqueda por voz no está disponible en este teléfono'),
        findsOneWidget,
      );
      expect(voz.escuchas, 0);
    });

    test('reconoce español de México', () {
      expect(ServicioVozDispositivo.idioma, 'es-MX');
    });
  });

  testWidgets('el botón de la barra dice «Ordenar» (solo ordena)',
      (tester) async {
    await montar(tester);

    expect(find.byTooltip('Ordenar'), findsOneWidget);
    expect(find.byTooltip('Filtros'), findsNothing);
  });

  testWidgets('los términos de ejemplo se llaman «Sugerencias»',
      (tester) async {
    await montar(tester);

    expect(find.text('Sugerencias'), findsOneWidget);
    expect(find.text('Búsquedas populares'), findsNothing);
  });

  group('#108 cada fallo de la API tiene su mensaje', () {
    Future<void> fallarCon(WidgetTester tester, Object error) async {
      await montar(
        tester,
        repositorio: _Repositorio(
          (_) => Future.delayed(
              const Duration(milliseconds: 10), () => throw error),
        ),
      );
      await tester.enterText(find.byType(TextField), 'audífonos');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
    }

    testWidgets('sin red pide revisar la conexión', (tester) async {
      await fallarCon(tester, const FalloBusqueda(TipoFalloBusqueda.sinRed));

      expect(find.textContaining('Revisa tu conexión'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    });

    testWidgets('servidor sin datos (503 SIN_DATOS) no culpa a la red',
        (tester) async {
      await fallarCon(tester, const FalloBusqueda(TipoFalloBusqueda.sinDatos));

      expect(find.textContaining('Revisa tu conexión'), findsNothing);
      expect(
        find.textContaining('todavía no tiene precios'),
        findsOneWidget,
      );
    });

    testWidgets('otro fallo del servidor tampoco culpa a la red',
        (tester) async {
      await fallarCon(tester, const FalloBusqueda(TipoFalloBusqueda.otro));

      expect(find.textContaining('Revisa tu conexión'), findsNothing);
      expect(
        find.textContaining('El servicio de precios no respondió'),
        findsOneWidget,
      );
    });
  });
}
