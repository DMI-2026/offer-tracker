import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/busqueda/servicio_cercania.dart';
import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/capacidades/servicio_ubicacion.dart';
import 'package:flutter_test/flutter_test.dart';

class _UbicacionFija implements ServicioUbicacion {
  @override
  Future<bool> servicioActivo() async => true;

  @override
  Future<EstadoPermiso> estado() async => throw UnimplementedError();

  @override
  Future<EstadoPermiso> solicitar() async => throw UnimplementedError();

  @override
  Future<PosicionAproximada?> obtener() async =>
      const PosicionAproximada(latitud: 19.70, longitud: -101.18);

  @override
  Future<void> abrirAjustes() async {}

  @override
  Future<void> abrirAjustesDelSistema() async {}
}

void main() {
  test('ordena las tiendas por cercanía a la ubicación del usuario', () async {
    final servicio = ServicioCercania(ubicacion: _UbicacionFija());
    final ofertas = [
      Oferta('Sears', 100, 'MXN', DateTime(2026)),
      Oferta('Amazon', 200, 'MXN', DateTime(2026)),
      Oferta('Mercado Libre', 300, 'MXN', DateTime(2026)),
    ];

    final ordenadas = await servicio.ordenar(ofertas);

    expect(ordenadas.first.tienda, 'Amazon');
    expect(ordenadas.last.tienda, 'Sears');
    expect(ofertas.first.tienda, 'Sears', reason: 'no muta la lista original');
  });
}
