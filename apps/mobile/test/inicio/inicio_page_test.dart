import 'package:cazaofertas/diseno/tema_app.dart';
import 'package:cazaofertas/inicio/inicio_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// #52: cada acción de Inicio lleva al destino correcto, con y sin los
/// callbacks opcionales.
void main() {
  late List<String> destinos;

  Future<void> montar(
    WidgetTester tester, {
    bool conTermino = true,
    bool conAlertas = true,
  }) async {
    destinos = [];
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: crearTemaApp(brightness: Brightness.light),
        home: InicioPage(
          irABuscar: () => destinos.add('buscar'),
          irABuscarTermino:
              conTermino ? (termino) => destinos.add('buscar:$termino') : null,
          irAAlertas: conAlertas ? () => destinos.add('alertas') : null,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('el botón principal abre Buscar', (tester) async {
    await montar(tester);

    await tester.tap(find.text('Buscar un producto'));

    expect(destinos, ['buscar']);
  });

  testWidgets(
      '#108 sin datos inventados: ni «Bajaron de precio», ni tarjeta fija, '
      'ni «Ver todo» que abría Buscar vacía', (tester) async {
    await montar(tester);

    expect(find.text('Bajaron de precio'), findsNothing);
    expect(find.text('Esta semana'), findsNothing);
    expect(find.text('Audífonos Bluetooth'), findsNothing);
    expect(find.text('Mejor precio encontrado'), findsNothing);
    expect(find.byKey(const Key('inicio-bajada-card')), findsNothing);
    expect(find.text('Ver todo'), findsNothing);
    // Las categorías siguen llevando a búsquedas reales.
    expect(find.text('Explora por categoría'), findsOneWidget);
  });

  testWidgets('cada categoría busca su término', (tester) async {
    await montar(tester);

    for (final categoria in ['Audio', 'Celulares', 'Cómputo', 'Gaming']) {
      await tester.ensureVisible(find.text(categoria));
      await tester.tap(find.text(categoria));
    }

    expect(destinos, [
      'buscar:audífonos',
      'buscar:celular',
      'buscar:monitor',
      'buscar:control',
    ]);
  });

  testWidgets('«Mis alertas» y el consejo abren Alertas', (tester) async {
    await montar(tester);

    await tester.tap(find.byTooltip('Mis alertas'));
    await tester.tap(
      find.text(
        'Crea una alerta y te avisamos cuando una oferta del día '
        'llegue a tu precio objetivo.',
      ),
    );

    expect(destinos, ['alertas', 'alertas']);
  });

  testWidgets('sin los callbacks opcionales, todo cae en Buscar',
      (tester) async {
    await montar(tester, conTermino: false, conAlertas: false);

    await tester.tap(find.text('Gaming'));
    await tester.tap(find.byTooltip('Mis alertas'));
    await tester.tap(
      find.text(
        'Crea una alerta y te avisamos cuando una oferta del día '
        'llegue a tu precio objetivo.',
      ),
    );

    expect(destinos, ['buscar', 'buscar', 'buscar']);
  });
}
