import 'package:flutter/material.dart';

import '../reporte.dart';

enum AccionReporte { verFoto, editar, borrar, compartir, whatsapp }

/// Un reporte de la lista «Mis reportes» con su menú de acciones.
class TarjetaReporte extends StatelessWidget {
  const TarjetaReporte({
    super.key,
    required this.reporte,
    required this.resumen,
    required this.onAccion,
  });

  final Reporte reporte;
  final String resumen;
  final ValueChanged<AccionReporte> onAccion;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(resumen),
        subtitle: Text(
          '${reporte.zona}${reporte.fotoUrl.isEmpty ? '' : ' · con foto'}',
        ),
        trailing: PopupMenuButton<AccionReporte>(
          key: Key('acciones-${reporte.id}'),
          tooltip: 'Acciones del reporte',
          onSelected: onAccion,
          itemBuilder: (context) => [
            if (reporte.fotoUrl.isNotEmpty)
              const PopupMenuItem(
                value: AccionReporte.verFoto,
                child: Text('Ver foto'),
              ),
            const PopupMenuItem(
              value: AccionReporte.editar,
              child: Text('Editar'),
            ),
            const PopupMenuItem(
              value: AccionReporte.borrar,
              child: Text('Borrar'),
            ),
            const PopupMenuItem(
              value: AccionReporte.compartir,
              child: Text('Compartir'),
            ),
            const PopupMenuItem(
              value: AccionReporte.whatsapp,
              child: Text('Enviar por WhatsApp'),
            ),
          ],
        ),
      ),
    );
  }
}
