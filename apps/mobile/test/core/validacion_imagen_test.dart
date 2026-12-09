import 'dart:io';

import 'package:cazaofertas/core/validacion.dart';
import 'package:cazaofertas/core/validacion_imagen.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> _jpeg() => [
      0xFF,
      0xD8,
      0xFF,
      0xE0,
      0x00,
      0x10,
      0x4A,
      0x46,
      0x49,
      0x46,
      0x00,
      0x01,
    ];

List<int> _png() => [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
    ];

List<int> _webp() => [
      ...'RIFF'.codeUnits,
      0x24,
      0x00,
      0x00,
      0x00,
      ...'WEBP'.codeUnits,
    ];

void main() {
  test('detecta JPEG, PNG y WebP por firma', () {
    expect(detectarTipoImagen(_jpeg()), TipoImagen.jpeg);
    expect(detectarTipoImagen(_png()), TipoImagen.png);
    expect(detectarTipoImagen(_webp()), TipoImagen.webp);
  });

  test('rechaza ZIP, SVG, PDF, vacío y truncado', () {
    expect(detectarTipoImagen([0x50, 0x4B, 0x03, 0x04]), isNull);
    expect(
        detectarTipoImagen(
            '<svg xmlns="http://www.w3.org/2000/svg">'.codeUnits),
        isNull);
    expect(detectarTipoImagen('%PDF-1.7'.codeUnits), isNull);
    expect(detectarTipoImagen(const []), isNull);
    expect(detectarTipoImagen([0xFF, 0xD8]), isNull);
  });

  test('un poliglota sigue siendo un JPEG por su cabecera', () {
    // La firma es válida; detectar HTML al final requeriría decodificar la
    // imagen completa. El control por magic bytes es la primera barrera.
    final bytes = [..._jpeg(), ...'<html><script>alert(1)</script>'.codeUnits];
    expect(detectarTipoImagen(bytes), TipoImagen.jpeg);
  });

  test('validarArchivoImagen acepta un JPEG real y reporta su tipo', () async {
    final carpeta = await Directory.systemTemp.createTemp('cazaofertas-img-');
    addTearDown(() => carpeta.delete(recursive: true));
    final archivo = File('${carpeta.path}/foto.jpg');
    await archivo.writeAsBytes(_jpeg());

    final resultado = await validarArchivoImagen(archivo.path);

    expect(resultado.valida, isTrue);
    expect(resultado.tipo, TipoImagen.jpeg);
  });

  test('validarArchivoImagen rechaza un archivo que no es imagen', () async {
    final carpeta = await Directory.systemTemp.createTemp('cazaofertas-img-');
    addTearDown(() => carpeta.delete(recursive: true));
    final archivo = File('${carpeta.path}/foto.jpg');
    await archivo.writeAsString('<html>no soy una imagen</html>');

    final resultado = await validarArchivoImagen(archivo.path);

    expect(resultado.valida, isFalse);
    expect(resultado.error, contains('no es una imagen'));
  });

  test('validarArchivoImagen rechaza vacío, inexistente y excedido', () async {
    final carpeta = await Directory.systemTemp.createTemp('cazaofertas-img-');
    addTearDown(() => carpeta.delete(recursive: true));

    final vacio = File('${carpeta.path}/vacio.jpg');
    await vacio.writeAsBytes(const []);
    expect((await validarArchivoImagen(vacio.path)).error, contains('vacío'));

    expect(
      (await validarArchivoImagen('${carpeta.path}/no-existe.jpg')).error,
      contains('No encontramos'),
    );

    final foto = File('${carpeta.path}/foto.jpg');
    await foto.writeAsBytes(_jpeg());
    final resultado = await validarArchivoImagen(foto.path, maxBytes: 4);
    expect(resultado.valida, isFalse);
    expect(resultado.error, mensajeFotoPesada);
  });

  test('D-17: el tope de la foto es fotoMaxBytes (300 000 bytes)', () async {
    expect(LimitesApp.fotoMaxBytes, 300000);
    final carpeta = await Directory.systemTemp.createTemp('cazaofertas-img-');
    addTearDown(() => carpeta.delete(recursive: true));

    final justo = File('${carpeta.path}/justo.jpg');
    await justo.writeAsBytes([..._jpeg(), ...List.filled(300000 - 12, 7)]);
    expect((await validarArchivoImagen(justo.path)).valida, isTrue);

    final pasado = File('${carpeta.path}/pasado.jpg');
    await pasado.writeAsBytes([..._jpeg(), ...List.filled(300000 - 11, 7)]);
    final resultado = await validarArchivoImagen(pasado.path);
    expect(resultado.valida, isFalse);
    expect(
      resultado.error,
      'La foto pesa demasiado; acércate más o elige otra',
    );
  });

  test('D-17: la foto de un reporte debe ser JPEG', () async {
    final carpeta = await Directory.systemTemp.createTemp('cazaofertas-img-');
    addTearDown(() => carpeta.delete(recursive: true));
    final jpeg = File('${carpeta.path}/foto.jpg')..writeAsBytesSync(_jpeg());
    final png = File('${carpeta.path}/foto.png')..writeAsBytesSync(_png());

    expect((await validarFotoReporte(jpeg.path)).valida, isTrue);
    final rechazada = await validarFotoReporte(png.path);
    expect(rechazada.valida, isFalse);
    expect(rechazada.error, contains('JPEG'));
  });
}
