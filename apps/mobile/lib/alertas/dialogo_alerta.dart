import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/formato.dart';
import '../core/validacion.dart';
import 'alerta_guardada.dart';

/// Texto que la persona escribió; la página lo valida.
typedef DatosAlerta = ({String termino, String precio});

/// Diálogo para crear o editar una alerta. Es dueño de sus controladores: se
/// liberan cuando el diálogo sale del árbol, no al volver de `showDialog`,
/// porque durante la animación de cierre los campos todavía los usan.
class DialogoAlerta extends StatefulWidget {
  const DialogoAlerta({super.key, this.alerta});

  final AlertaGuardada? alerta;

  static Future<DatosAlerta?> mostrar(
    BuildContext context, {
    AlertaGuardada? alerta,
  }) =>
      showDialog<DatosAlerta>(
        context: context,
        builder: (_) => DialogoAlerta(alerta: alerta),
      );

  @override
  State<DialogoAlerta> createState() => _DialogoAlertaState();
}

class _DialogoAlertaState extends State<DialogoAlerta> {
  late final _termino = TextEditingController(
    text: widget.alerta?.termino ?? '',
  );
  late final _precio = TextEditingController(
    text: switch (widget.alerta) {
      final alerta? => FormatoPrecio.textoEditable(alerta.objetivoCentavos),
      null => '',
    },
  );

  @override
  void dispose() {
    _termino.dispose();
    _precio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.alerta == null ? 'Nueva alerta' : 'Editar alerta'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('alerta-termino'),
            controller: _termino,
            maxLength: LimitesApp.productoMax,
            inputFormatters: [
              LengthLimitingTextInputFormatter(LimitesApp.productoMax),
            ],
            decoration: const InputDecoration(
              labelText: 'Producto',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('alerta-precio'),
            controller: _precio,
            keyboardType: EntradaPrecio.teclado,
            inputFormatters: EntradaPrecio.formateadores,
            decoration: const InputDecoration(
              labelText: 'Precio objetivo en pesos',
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
          key: const Key('alerta-guardar'),
          onPressed: () => Navigator.pop<DatosAlerta>(
            context,
            (termino: _termino.text, precio: _precio.text),
          ),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
