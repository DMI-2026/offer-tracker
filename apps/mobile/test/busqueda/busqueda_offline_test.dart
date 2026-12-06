import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/repositorio_productos_con_cache.dart';
import 'package:cazaofertas/busqueda/servicio_conectividad.dart';
import 'package:cazaofertas/busqueda/busqueda_page.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repositorio implements RepositorioProductos {
  bool fallar = false;

  @override
  Future<List<Oferta>> buscar(String consulta) async {
    if (fallar) throw StateError('Sin red');
    return [Oferta('Tienda', 49900, 'MXN', DateTime(2026, 11, 28))];
  }
}

class _SinConexion implements ServicioConectividad {
  @override
  Future<bool> hayConexion() async => false;
}

void main() {
  testWidgets(
    'sin conexión muestra aviso y el último resultado guardado (F7)',
    (tester) async {
      final original = _Repositorio();
      final cache = RepositorioProductosConCache(original);
      await cache.buscar('audifonos'); //deja caché
      original.fallar = true;

      await tester.pumpWidget(
        MaterialApp(
          home: BusquedaPage(repositorio: cache, conectividad: _SinConexion()),
        ),
      );
      await tester.enterText(find.byType(TextField), 'audifonos');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Sin conexión · mostrando el último resultado'),
        findsOneWidget,
      );
      expect(find.textContaining('Ofertas para'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Reintentar'), findsOneWidget);
    },
  );
}
