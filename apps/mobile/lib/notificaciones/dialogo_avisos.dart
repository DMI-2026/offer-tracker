import 'package:flutter/material.dart';

import '../ajustes/servicio_permisos.dart';
import '../diseno/dialogo_confirmacion.dart';
import 'servicio_avisos_push.dart';

/// Qué hacen los avisos de precio, en una frase que coincide con el servidor
/// (apps/api/src/servicios/avisosServicio.js).
const textoAvisosPrecio = 'Te avisamos cuando una oferta llegue a tu precio '
    'objetivo: cada 30 minutos revisamos las ofertas del día y, si alguna '
    'cuyo título contiene tu búsqueda cuesta lo mismo o menos que tu '
    'objetivo, te llega una notificación.';

/// Explica para qué son los avisos antes de pedir el permiso (P3) y, si se
/// concede, registra el teléfono. Devuelve si quedaron activos. Si se niega,
/// las alertas siguen guardadas y se revisan dentro de la app.
Future<bool> pedirAvisosExplicado(
  BuildContext context,
  ServicioAvisosPush avisos,
) async {
  var estado = await avisos.estadoPermiso();
  if (!context.mounted) return false;
  if (estado == EstadoPermisoNotificaciones.concedido) {
    return avisos.activar();
  }
  if (estado == EstadoPermisoNotificaciones.denegadoPermanentemente) {
    final abrir = await confirmar(
      context,
      titulo: 'Notificaciones bloqueadas',
      mensaje: '$textoAvisosPrecio\n\nLas notificaciones están bloqueadas '
          'para Cazaofertas. Actívalas en los ajustes del sistema; mientras '
          'tanto tus alertas siguen guardadas.',
      cancelar: 'Ahora no',
      aceptar: 'Abrir ajustes',
    );
    if (abrir) await avisos.abrirAjustesDelSistema();
    return false;
  }
  final acepto = await confirmar(
    context,
    titulo: 'Avisos de precio',
    mensaje: '$textoAvisosPrecio\n\nSi dices que no, tus alertas siguen '
        'guardadas y puedes revisarlas en la app.',
    cancelar: 'Ahora no',
    aceptar: 'Permitir',
  );
  if (!acepto) return false;
  estado = await avisos.solicitarPermiso();
  if (estado != EstadoPermisoNotificaciones.concedido) return false;
  return avisos.activar();
}
