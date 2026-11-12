import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class RepositorioPrueba implements RepositorioProductos {
  RepositorioPrueba(this.responder);
  final Future<List<Oferta>> Function(String) responder;
  @override
  Future<List<Oferta>> buscar(String consulta) => responder(consulta);
}

void main() {
  testWidgets('la pantalla inicial pide un producto', (tester) async {
    await tester.pumpWidget(
        CazaofertasApp(repositorio: RepositorioPrueba((_) async => [])));
    expect(find.text('Cazaofertas'), findsOneWidget);
    expect(find.text('Escribe un producto para ver dónde está más barato.'),
        findsOneWidget);
  });

  testWidgets('al escribir muestra la consulta y sus ofertas', (tester) async {
    await tester.pumpWidget(
        CazaofertasApp(repositorio: RepositorioPrueba((consulta) async {
      expect(consulta, 'audifonos');
      return [Oferta('Tienda A', 45025, 'MXN', DateTime(2026, 11, 11, 13, 30))];
    })));
    await tester.enterText(find.byType(TextField), 'audifonos');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Ofertas para "audifonos"'), findsOneWidget);
    expect(find.text('Tienda A'), findsOneWidget);
    expect(find.text('450.25 MXN'), findsOneWidget);
    expect(find.text('Actualizado: 11/11/2026 13:30'), findsOneWidget);
  });

  testWidgets('informa cuando el catálogo no tiene coincidencias',
      (tester) async {
    await tester.pumpWidget(
        CazaofertasApp(repositorio: RepositorioPrueba((_) async => [])));
    await tester.enterText(find.byType(TextField), 'teclado');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Sin ofertas para este producto.'), findsOneWidget);
  });
}
