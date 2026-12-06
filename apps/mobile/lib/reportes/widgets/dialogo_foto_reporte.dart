import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Muestra la foto de un reporte descargada con la sesión del dueño (#49).
/// [descarga] devuelve null si no se pudo obtener.
Future<void> mostrarFotoReporte(
  BuildContext context, {
  required String titulo,
  required Future<Uint8List?> descarga,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: SizedBox(
        width: 320,
        child: FutureBuilder<Uint8List?>(
          future: descarga,
          builder: (context, estado) {
            if (estado.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final bytes = estado.data;
            if (bytes == null) {
              return const Text('No se pudo cargar la foto.');
            }
            return ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                bytes,
                key: const Key('foto-reporte'),
                fit: BoxFit.contain,
                semanticLabel: 'Foto del reporte',
                errorBuilder: (context, error, stack) =>
                    const Text('No se pudo mostrar la foto.'),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
}
