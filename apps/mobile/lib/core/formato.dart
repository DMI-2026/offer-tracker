/// Formato de precios y fechas en un solo lugar.
class FormatoPrecio {
  const FormatoPrecio._();

  /// 129900 -> "$1,299"
  static String pesos(int centavos) {
    final enteros = (centavos / 100).round();
    final texto = enteros.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < texto.length; i++) {
      if (i > 0 && (texto.length - i) % 3 == 0) buffer.write(',');
      buffer.write(texto[i]);
    }
    return '\$${buffer.toString()}';
  }
}

class FormatoFecha {
  const FormatoFecha._();

  /// "2026-11-29T..." -> "29/11"
  static String corta(String iso) {
    final partes = iso.split('T').first.split('-');
    if (partes.length != 3) return '';
    return '${partes[2]}/${partes[1]}';
  }
}
