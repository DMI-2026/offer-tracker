import 'package:cazaofertas/core/registro.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registra el contexto y el tipo, nunca el mensaje del error', () {
    final impresos = <String?>[];
    final original = debugPrint;
    debugPrint = (String? mensaje, {int? wrapWidth}) => impresos.add(mensaje);
    addTearDown(() => debugPrint = original);

    registrarFallo(
      'Recordatorio no programado',
      StateError('token abc123 de ana@correo.com'),
    );

    expect(impresos, ['Recordatorio no programado: StateError']);
  });
}
