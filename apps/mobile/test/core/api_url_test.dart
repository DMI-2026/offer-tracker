import 'package:cazaofertas/core/api_url.dart';
import 'package:flutter_test/flutter_test.dart';

/// D-11: la URL de la API sale de `--dart-define=API_BASE_URL`; sin él, el
/// APK de release usa el servidor y la depuración usa localhost.
void main() {
  final invalida = Uri.parse('https://api-cazaofertas.invalid');

  test('release sin API_BASE_URL usa el servidor de producción', () {
    expect(
      resolverUrlApi('', depuracion: false),
      Uri.parse('https://cazaofertas.duckdns.org'),
    );
    expect(urlApiProduccion, 'https://cazaofertas.duckdns.org');
  });

  test('depuración sin API_BASE_URL usa la API local', () {
    expect(
      resolverUrlApi('', depuracion: true),
      Uri.parse('http://localhost:3000'),
    );
  });

  test('una URL https definida se respeta en release y en depuración', () {
    for (final depuracion in [false, true]) {
      expect(
        resolverUrlApi('https://otra.example', depuracion: depuracion),
        Uri.parse('https://otra.example'),
      );
    }
  });

  test('http solo se acepta para localhost o el emulador en depuración', () {
    expect(
      resolverUrlApi('http://10.0.2.2:3000', depuracion: true),
      Uri.parse('http://10.0.2.2:3000'),
    );
    expect(
        resolverUrlApi('http://localhost:3000', depuracion: false), invalida);
    expect(resolverUrlApi('http://otra.example', depuracion: true), invalida);
  });

  test('un texto sin anfitrión se descarta sin tumbar el arranque', () {
    expect(resolverUrlApi('no-es-url', depuracion: false), invalida);
    expect(resolverUrlApi('https://', depuracion: false), invalida);
  });
}
