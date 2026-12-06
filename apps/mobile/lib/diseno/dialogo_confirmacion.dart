import 'package:flutter/material.dart';

/// Diálogo de dos opciones. Devuelve `true` solo si se eligió [aceptar];
/// cerrarlo tocando fuera cuenta como [cancelar].
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String cancelar,
  required String aceptar,
}) async {
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelar),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(aceptar),
        ),
      ],
    ),
  );
  return respuesta == true;
}
