// Ajustes y privacidad dentro de Cuenta, con el mismo contenido que la web.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'identidad.dart';
import 'ui.dart';

class BloqueAjustes extends StatelessWidget {
  const BloqueAjustes({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(0, 18, 0, 6),
          child: Text('AJUSTES Y PRIVACIDAD', style: Caza.seccion),
        ),
        _fila(
          icono: 'privacidad',
          titulo: 'Permisos',
          detalle:
              'La app los pide cuando los usas: cámara al reportar, ubicación al reportar y avisos al crear una alerta.',
        ),
        FutureBuilder<List<String>>(
          future: SharedPreferences.getInstance().then(
              (p) => p.getStringList('cazaofertas.reportes') ?? <String>[]),
          builder: (context, snapshot) {
            final total = snapshot.data?.length ?? 0;
            return _fila(
              icono: 'reporte',
              titulo: 'Mis reportes',
              detalle: total == 0
                  ? 'Aún no reportas precios. Se hace desde la ficha de un producto.'
                  : '$total guardados en tu cuenta.',
            );
          },
        ),
        _fila(
          icono: 'privacidad',
          titulo: 'Inventario de datos',
          detalle:
              'Correo y nombre para tu cuenta; foto, zona y precio solo en tu reporte; nada de anuncios ni rastreo.',
        ),
        _fila(
          icono: 'documento',
          titulo: 'Aviso de privacidad',
          detalle: 'Simplificado y con la fuente de las ofertas.',
          accion: TextButton(
            onPressed: () => launchUrl(
              Uri.parse('https://dmi-2026.github.io/offer-tracker/legal.html'),
              mode: LaunchMode.externalApplication,
            ),
            child: const Text(
              'Ver',
              style: TextStyle(
                fontFamily: Caza.ui,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Caza.tinta,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fila({
    required String icono,
    required String titulo,
    required String detalle,
    Widget? accion,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Caza.linea)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Caza.arena,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(iconoDe(icono), size: 17, color: Caza.tinta),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Caza.tinta,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detalle,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 10.5,
                    height: 1.4,
                    color: Caza.muted,
                  ),
                ),
              ],
            ),
          ),
          if (accion != null) accion,
        ],
      ),
    );
  }
}
