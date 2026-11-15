import 'package:cazaofertas/nube/oferta_nube.dart';
import 'package:cazaofertas/nube/ofertas_nube_controller.dart';
import 'package:cazaofertas/nube/repositorio_ofertas_nube.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayudas/fakes_firebase.dart';

void main() {
  test('permission-denied se traduce a un mensaje de rol', () async {
    final controller = OfertasNubeController(
      OfertasNubeFake(errorAlCrear: const PermisoNube()),
    );

    final ok = await controller.crear(
      producto: 'Audífonos',
      tienda: 'Tienda A',
      precioCentavos: 49900,
    );

    expect(ok, isFalse);
    expect(controller.error, contains('Solo una cuenta editora'));
  });

  test('traduce los códigos principales de Firestore', () {
    expect(nubeFailureDesde('permission-denied'), isA<PermisoNube>());
    expect(nubeFailureDesde('unavailable'), isA<ConexionNube>());
    expect(nubeFailureDesde('nuevo'), isA<NubeDesconocida>());
  });

  test('crear guarda la oferta y la deja ordenada por producto', () async {
    final controller = OfertasNubeController(
      OfertasNubeFake(
        iniciales: const [
          OfertaNube(
            id: 'oferta-1',
            producto: 'Zapatos',
            tienda: 'Tienda A',
            precioCentavos: 89900,
            moneda: 'MXN',
            activa: true,
          ),
        ],
      ),
    );

    await controller.cargar();
    final guardada = await controller.crear(
      producto: 'Audífonos',
      tienda: 'Tienda B',
      precioCentavos: 49900,
    );

    expect(guardada, isTrue);
    expect(controller.error, isEmpty);
    expect(
      controller.ofertas.map((oferta) => oferta.producto).toList(),
      ['Audífonos', 'Zapatos'],
    );
  });
}
