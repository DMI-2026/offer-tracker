import 'package:flutter/material.dart';

import '../diseno/dialogo_confirmacion.dart';
import 'estado_permiso.dart';

/// Explica para qué se usa un permiso antes de pedirlo al sistema y, si quedó
/// bloqueado, ofrece abrir Ajustes. Devuelve `true` solo si quedó concedido;
/// en cualquier otro caso la pantalla ofrece su alternativa (galería, zona).
///
/// Con [consultar], si el permiso ya está concedido no se repite la
/// explicación.
Future<bool> pedirPermisoExplicado(
  BuildContext context, {
  required String titulo,
  required String explicacion,
  required Future<EstadoPermiso> Function() solicitar,
  required Future<void> Function() abrirAjustes,
  Future<EstadoPermiso> Function()? consultar,
}) async {
  if (consultar != null && await consultar() == EstadoPermiso.concedido) {
    return true;
  }
  if (!context.mounted) return false;
  final acepto = await confirmar(
    context,
    titulo: titulo,
    mensaje: explicacion,
    cancelar: 'Ahora no',
    aceptar: 'Continuar',
  );
  if (!acepto) return false;
  final estado = await solicitar();
  if (estado == EstadoPermiso.concedido) return true;
  if (estado == EstadoPermiso.denegadoPermanentemente && context.mounted) {
    final abrir = await confirmar(
      context,
      titulo: 'Permiso bloqueado',
      mensaje:
          '$titulo está bloqueado. Ve a Ajustes del sistema y habilítalo para usar esta función; mientras tanto puedes continuar sin ella.',
      cancelar: 'Continuar sin',
      aceptar: 'Abrir ajustes',
    );
    if (abrir) await abrirAjustes();
  }
  return false;
}
