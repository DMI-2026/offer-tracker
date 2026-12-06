import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formato.dart';
import '../../core/validacion.dart';
import '../reporte.dart';

/// Texto que la persona escribió al editar; la página lo valida.
typedef EdicionReporte = ({String tienda, String precio});

/// Diálogo para editar tienda y precio de un reporte.
///
/// Es dueño de sus controladores: se liberan cuando el diálogo sale del árbol,
/// no al volver de `showDialog`, porque durante la animación de cierre los
/// campos todavía los usan.
class DialogoEditarReporte extends StatefulWidget {
  const DialogoEditarReporte({super.key, required this.reporte});

  final Reporte reporte;

  static Future<EdicionReporte?> mostrar(
    BuildContext context,
    Reporte reporte,
  ) =>
      showDialog<EdicionReporte>(
        context: context,
        builder: (_) => DialogoEditarReporte(reporte: reporte),
      );

  @override
  State<DialogoEditarReporte> createState() => _DialogoEditarReporteState();
}

class _DialogoEditarReporteState extends State<DialogoEditarReporte> {
  late final _tienda = TextEditingController(text: widget.reporte.tienda);
  late final _precio = TextEditingController(
    text: FormatoPrecio.textoEditable(widget.reporte.precioCentavos),
  );

  @override
  void dispose() {
    _tienda.dispose();
    _precio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar reporte'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('editar-tienda'),
            controller: _tienda,
            maxLength: LimitesApp.tiendaMax,
            inputFormatters: [
              LengthLimitingTextInputFormatter(LimitesApp.tiendaMax),
            ],
            decoration: const InputDecoration(
              labelText: 'Tienda',
              counterText: '',
            ),
          ),
          TextField(
            key: const Key('editar-precio'),
            controller: _precio,
            keyboardType: EntradaPrecio.teclado,
            inputFormatters: EntradaPrecio.formateadores,
            decoration: const InputDecoration(
              labelText: EntradaPrecio.etiqueta,
              hintText: EntradaPrecio.ejemplo,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop<EdicionReporte>(
            context,
            (tienda: _tienda.text, precio: _precio.text),
          ),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
