import 'package:cazaofertas/core/formato.dart';
import 'package:cazaofertas/core/validacion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('límites de producto, tienda, descripción y zona', () {
    expect(Validadores.producto('Audífonos'), isNull);
    expect(Validadores.producto('A'), isNotNull);
    expect(Validadores.producto('x' * 121), isNotNull);
    expect(Validadores.tienda('Amazon'), isNull);
    expect(Validadores.tienda('A'), isNotNull);
    expect(Validadores.descripcion('x' * 500), isNull);
    expect(Validadores.descripcion('x' * 501), isNotNull);
    expect(Validadores.zona('Centro'), isNull);
    expect(Validadores.zona(''), isNotNull);
  });

  test('contraseña de 10 a 64 con composición y sin el correo', () {
    expect(Validadores.contrasena('Segura123!'), isNull);
    expect(Validadores.contrasena('Corta1!'), contains('al menos 10'));
    expect(Validadores.contrasena('a' * 65 + 'A1!'), contains('64'));
    expect(Validadores.contrasena('sinmayusculas1!'), isNotNull);
    expect(
      Validadores.contrasena('victor123!A', correo: 'victor@example.com'),
      contains('correo'),
    );
  });

  test('correo y nombre con límites', () {
    expect(Validadores.correo('persona@example.com'), isNull);
    expect(Validadores.correo('sin-arroba'), isNotNull);
    expect(Validadores.correo('${'x' * 250}@b.co'), isNotNull);
    expect(Validadores.nombre('Ana'), isNull);
    expect(Validadores.nombre('A'), isNotNull);
    expect(Validadores.nombre('x' * 61), isNotNull);
  });

  test('precio desde texto rechaza negativos, decimales largos e infinito', () {
    expect(Validadores.precioDesdeTexto('499'), 49900);
    expect(Validadores.precioDesdeTexto('499.99'), 49999);
    expect(Validadores.precioDesdeTexto('499.999'), isNull);
    expect(Validadores.precioDesdeTexto('0'), isNull);
    expect(Validadores.precioDesdeTexto('-5'), isNull);
    expect(Validadores.precioDesdeTexto('Infinity'), isNull);
    expect(Validadores.precioCentavos(49900), isNull);
    expect(Validadores.precioCentavos(0), isNotNull);
  });

  test('recortar respeta el máximo y FormatoPrecio agrupa miles', () {
    expect(Validadores.recortar('x' * 200, LimitesApp.busquedaMax).length, 80);
    expect(Validadores.recortar('  hola  ', 80), 'hola');
    expect(FormatoPrecio.pesos(129900), r'$1,299');
    expect(FormatoPrecio.pesos(49900), r'$499');
    expect(FormatoFecha.corta('2026-11-29T10:00:00'), '29/11');
  });
}
