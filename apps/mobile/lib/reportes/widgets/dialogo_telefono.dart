import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pide el teléfono para abrir WhatsApp. Es dueño de su controlador por la
/// misma razón que `DialogoEditarReporte`.
class DialogoTelefono extends StatefulWidget {
  const DialogoTelefono({super.key});

  static Future<String?> mostrar(BuildContext context) => showDialog<String>(
        context: context,
        builder: (_) => const DialogoTelefono(),
      );

  @override
  State<DialogoTelefono> createState() => _DialogoTelefonoState();
}

class _DialogoTelefonoState extends State<DialogoTelefono> {
  final _telefono = TextEditingController();

  @override
  void dispose() {
    _telefono.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enviar por WhatsApp'),
      content: TextField(
        key: const Key('whatsapp-telefono'),
        controller: _telefono,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(15),
        ],
        decoration: const InputDecoration(
          labelText: 'Teléfono a 10 dígitos',
          hintText: '55 1234 5678',
          helperText: 'Si es de México agregamos la lada 52; de otro país, '
              'escríbelo con su lada.',
          helperMaxLines: 2,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _telefono.text),
          child: const Text('Abrir WhatsApp'),
        ),
      ],
    );
  }
}
