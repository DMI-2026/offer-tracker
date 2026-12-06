import 'package:flutter/foundation.dart';

/// Documento leído de Firestore, desacoplado del SDK para poder probarlo.
typedef DocumentoLeido = ({String id, Map<String, dynamic>? datos});

/// Convierte documentos en modelos sin que uno mal formado rompa la lista.
///
/// Un documento con tipos inesperados (por ejemplo, escrito por otra versión
/// de la app o desde la consola) se omite y se registra solo la colección y
/// el tipo de error: nunca el id ni el contenido, que pueden ser datos
/// personales.
List<T> leerDocumentos<T>(
  Iterable<DocumentoLeido> documentos,
  T Function(String id, Map<String, Object?> datos) convertir, {
  required String coleccion,
  void Function(String mensaje) registrar = _registrarEnConsola,
}) {
  final validos = <T>[];
  for (final documento in documentos) {
    try {
      validos.add(
        convertir(documento.id, documento.datos ?? const <String, Object?>{}),
      );
    } catch (error) {
      registrar('Documento ignorado en $coleccion: ${error.runtimeType}');
    }
  }
  return List.unmodifiable(validos);
}

void _registrarEnConsola(String mensaje) => debugPrint(mensaje);
