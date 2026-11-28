import 'package:cazaofertas/busqueda/servicio_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el servicio de voz devuelve el texto reconocido', () async {
    final voz = ServicioVozFalso(resultado: 'Audífonos');
    expect(await voz.disponible(), isTrue);
    expect(await voz.escuchar(), 'Audífonos');
    expect(voz.llamadas, 1);
  });

  test('si no hay micrófono no se fuerza la búsqueda', () async {
    final voz = ServicioVozFalso(
      hayServicio: false,
      resultado: null,
    );
    expect(await voz.disponible(), isFalse);
    expect(await voz.escuchar(), isNull);
  });
}
