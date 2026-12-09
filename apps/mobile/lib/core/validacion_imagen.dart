import 'dart:io';

import 'validacion.dart';

/// Tipos de imagen que la app acepta para la foto de un reporte.
enum TipoImagen {
  jpeg,
  png,
  webp;

  String get mimeType => switch (this) {
        TipoImagen.jpeg => 'image/jpeg',
        TipoImagen.png => 'image/png',
        TipoImagen.webp => 'image/webp',
      };
}

/// Elige el tipo real por los bytes de cabecera, nunca por la extensión.
///
/// Un archivo llamado `.jpg` puede ser un ZIP, HTML o un ejecutable.
TipoImagen? detectarTipoImagen(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return TipoImagen.jpeg;
  }
  const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytes.length >= png.length) {
    var coincide = true;
    for (var i = 0; i < png.length; i++) {
      if (bytes[i] != png[i]) {
        coincide = false;
        break;
      }
    }
    if (coincide) return TipoImagen.png;
  }
  if (bytes.length >= 12) {
    final riff = String.fromCharCodes(bytes.sublist(0, 4));
    final webp = String.fromCharCodes(bytes.sublist(8, 12));
    if (riff == 'RIFF' && webp == 'WEBP') return TipoImagen.webp;
  }
  return null;
}

class ResultadoImagen {
  const ResultadoImagen.valida(this.tipo) : error = null;
  const ResultadoImagen.invalida(this.error) : tipo = null;

  final TipoImagen? tipo;
  final String? error;

  bool get valida => tipo != null;
}

const _cabeceraBytes = 12;

/// D-17: mensaje cuando la foto, ya reducida, pasa de `fotoMaxBytes`.
const mensajeFotoPesada = 'La foto pesa demasiado; acércate más o elige otra';

/// Valida tamaño y firma real de un archivo antes de guardarlo o subirlo.
Future<ResultadoImagen> validarArchivoImagen(
  String ruta, {
  int maxBytes = LimitesApp.fotoMaxBytes,
}) async {
  final archivo = File(ruta);
  try {
    if (!await archivo.exists()) {
      return const ResultadoImagen.invalida(
        'No encontramos la imagen seleccionada.',
      );
    }
    final largo = await archivo.length();
    if (largo <= 0) {
      return const ResultadoImagen.invalida('El archivo está vacío.');
    }
    if (largo > maxBytes) {
      return const ResultadoImagen.invalida(mensajeFotoPesada);
    }
    final lector = await archivo.open();
    try {
      final bytes = await lector.read(_cabeceraBytes);
      final tipo = detectarTipoImagen(bytes);
      if (tipo == null) {
        return const ResultadoImagen.invalida(
          'El archivo no es una imagen JPEG, PNG o WebP.',
        );
      }
      return ResultadoImagen.valida(tipo);
    } finally {
      await lector.close();
    }
  } on FileSystemException {
    return const ResultadoImagen.invalida('No se pudo leer el archivo.');
  }
}

class ImagenInvalidaException implements Exception {
  const ImagenInvalidaException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// D-17: la foto de un reporte se sube como JPEG de a lo más `fotoMaxBytes`.
/// Además del tamaño y la firma real, exige que sea JPEG (las reglas de
/// `fotos` solo aceptan `image/jpeg`).
Future<ResultadoImagen> validarFotoReporte(String ruta) async {
  final resultado = await validarArchivoImagen(ruta);
  if (resultado.valida && resultado.tipo != TipoImagen.jpeg) {
    return const ResultadoImagen.invalida(
      'La foto debe ser JPEG; toma una con la cámara o elige otra.',
    );
  }
  return resultado;
}
