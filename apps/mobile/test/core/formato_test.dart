import 'package:cazaofertas/core/formato.dart';
import 'package:cazaofertas/core/validacion.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('textoEditable muestra pesos con centavos solo si los hay', () {
    expect(FormatoPrecio.textoEditable(15900), '159');
    expect(FormatoPrecio.textoEditable(15950), '159.50');
    expect(FormatoPrecio.textoEditable(15905), '159.05');
    expect(FormatoPrecio.textoEditable(1), '0.01');
    expect(FormatoPrecio.textoEditable(1000000000000), '10000000000');
  });

  test(
      'textoEditable y precioDesdeTexto son inversos: editar no cambia el precio',
      () {
    for (final centavos in [1, 99, 100, 15900, 15950, 129999, 10000000000]) {
      expect(
        Validadores.precioDesdeTexto(FormatoPrecio.textoEditable(centavos)),
        centavos,
        reason: 'centavos=$centavos',
      );
    }
  });

  test('el formateador de precio acepta pesos con hasta dos decimales', () {
    final formateadores = EntradaPrecio.formateadores;
    String aplicar(String texto) {
      var valor = TextEditingValue(
        text: texto,
        selection: TextSelection.collapsed(offset: texto.length),
      );
      for (final f in formateadores) {
        valor = f.formatEditUpdate(TextEditingValue.empty, valor);
      }
      return valor.text;
    }

    expect(aplicar('1299.50'), '1299.50');
    expect(aplicar('1299.505'), '1299.50');
    expect(aplicar('12a9'), '12');
    expect(aplicar('-5'), '');
    expect(aplicar('1.2.3'), '1.2');
    // Teclados en español escriben coma decimal.
    expect(aplicar('99,90'), '99.90');
  });
}
