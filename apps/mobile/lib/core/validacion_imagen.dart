import 'dart:io';

import 'validacion.dart';

/// Tipos de imagen que la app acepta antes de subirlas a Storage.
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
/// Un archivo llamado `.jpg` puede ser un ZIP, HTML o un ejecutable; esto es
/// justo lo que las reglas de Storage no pueden comprobar por sí solas.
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

/// Valida tamaño y firma real de un archivo antes de mandarlo a la nube.
Future<ResultadoImagen> validarArchivoImagen(
  String ruta, {
  int maxBytes = LimitesApp.imagenMaxBytes,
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
      return const ResultadoImagen.invalida(
        'La imagen supera el límite de 5 MB.',
      );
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
