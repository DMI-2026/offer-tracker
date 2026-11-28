import 'package:cazaofertas/nivelacion_t3/repositorio_ofertas_falso.dart';
import 'package:flutter_test/flutter_test.dart';

// IA: Pruebas propuestas con ChatGPT y revisadas para validar el reintento.
void main() {
  test('falla una vez y después devuelve cinco ofertas', () async {
    final repositorio = RepositorioOfertasFalso(espera: Duration.zero);

    await expectLater(repositorio.obtener(), throwsException);

    final ofertas = await repositorio.obtener();
    expect(ofertas, hasLength(5));
    expect(ofertas.first.producto, 'Audífonos Bluetooth');
  });
}
