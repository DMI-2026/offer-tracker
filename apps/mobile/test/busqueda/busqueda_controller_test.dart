import 'package:cazaofertas/busqueda/busqueda_controller.dart';
import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/repositorio_productos_con_cache.dart';
import 'package:cazaofertas/busqueda/servicio_conectividad.dart';
import 'package:cazaofertas/core/validacion.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepositorioFijo implements RepositorioProductos {
  _RepositorioFijo(this.ofertas);

  List<Oferta> ofertas;
  int llamadas = 0;

  @override
  Future<List<Oferta>> buscar(String consulta) async {
    llamadas++;
    return ofertas;
  }
}

class _Conectividad implements ServicioConectividad {
  _Conectividad(this.conectado);

  bool conectado;

  @override
  Future<bool> hayConexion() async => conectado;
}

List<Oferta> _ofertas() => [
      Oferta('Zeta', 90000, 'MXN', DateTime(2026, 12, 1)),
      Oferta('Alfa', 50000, 'MXN', DateTime(2026, 12, 2)),
      Oferta('Beta', 70000, 'MXN', DateTime(2026, 12, 3)),
    ];

void main() {
  test('editar recorta al máximo y guarda la consulta', () {
    final controller = BusquedaController(repositorio: _RepositorioFijo([]));
    addTearDown(controller.dispose);

    final devuelto = controller.editar('  ${'x' * 200}  ');

    expect(devuelto.length, LimitesApp.busquedaMax);
    expect(controller.consulta.length, LimitesApp.busquedaMax);
  });

  test('ordenar aplica menor, mayor y tienda A-Z sin mutar la lista', () {
    final original = _ofertas();
    final controller =
        BusquedaController(repositorio: _RepositorioFijo(original));
    addTearDown(controller.dispose);

    expect(
      controller.ordenar(original).map((o) => o.tienda),
      ['Alfa', 'Beta', 'Zeta'],
    );
    controller.cambiarOrden(OrdenOfertas.mayorPrecio);
    expect(
      controller.ordenar(original).map((o) => o.precioCentavos),
      [90000, 70000, 50000],
    );
    controller.cambiarOrden(OrdenOfertas.tiendaAZ);
    expect(
      controller.ordenar(original).map((o) => o.tienda),
      ['Alfa', 'Beta', 'Zeta'],
    );
    expect(original.map((o) => o.tienda), ['Zeta', 'Alfa', 'Beta']);
  });

  test('sin conexión usa la caché y marca modo offline', () async {
    final original = _RepositorioFijo(_ofertas());
    final cache = RepositorioProductosConCache(original);
    await cache.buscar('audifonos');

    final controller = BusquedaController(
      repositorio: cache,
      conectividad: _Conectividad(false),
      consultaInicial: 'audifonos',
    );
    addTearDown(controller.dispose);

    await controller.buscar();

    expect(controller.modoOffline, isTrue);
    expect(await controller.resultados, hasLength(3));
  });

  test('limpiar reinicia consulta, resultados y modo offline', () async {
    final controller = BusquedaController(
      repositorio: _RepositorioFijo(_ofertas()),
      conectividad: _Conectividad(false),
      consultaInicial: 'audifonos',
    );
    addTearDown(controller.dispose);
    await controller.buscar();

    controller.limpiar();

    expect(controller.consulta, isEmpty);
    expect(controller.resultados, isNull);
    expect(controller.modoOffline, isFalse);
  });
}
