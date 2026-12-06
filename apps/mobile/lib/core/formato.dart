import 'package:flutter/services.dart';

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

  /// Texto para precargar un campo de precio en pesos: 15900 -> "159",
  /// 15950 -> "159.50". Es el inverso de `Validadores.precioDesdeTexto`, así
  /// que editar sin tocar el campo conserva el precio.
  static String textoEditable(int centavos) {
    final pesos = centavos ~/ 100;
    final resto = centavos % 100;
    return resto == 0 ? '$pesos' : '$pesos.${resto.toString().padLeft(2, '0')}';
  }
}

/// Configuración común de los campos de precio: se escriben en pesos, con
/// hasta dos decimales (punto o coma).
class EntradaPrecio {
  const EntradaPrecio._();

  static const String etiqueta = 'Precio en pesos';
  static const String ejemplo = 'Ej. 1299 o 1299.50';
  static const TextInputType teclado = TextInputType.numberWithOptions(
    decimal: true,
  );

  static final List<TextInputFormatter> formateadores = [
    // Teclados en español escriben coma decimal.
    TextInputFormatter.withFunction(
      (_, nuevo) => nuevo.copyWith(text: nuevo.text.replaceAll(',', '.')),
    ),
    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
    // 100 000 000 pesos (el máximo) más punto y dos decimales.
    LengthLimitingTextInputFormatter(12),
  ];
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
