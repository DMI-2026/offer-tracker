import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/formato.dart';
import '../core/validacion.dart';

/// Texto que la persona escribió; la página lo valida.
typedef DatosFavorito = ({String producto, String tienda, String precio});

/// Diálogo para guardar un favorito a mano. Es dueño de sus controladores por
/// la misma razón que `DialogoAlerta`.
class DialogoFavorito extends StatefulWidget {
  const DialogoFavorito({super.key});

  static Future<DatosFavorito?> mostrar(BuildContext context) =>
      showDialog<DatosFavorito>(
        context: context,
        builder: (_) => const DialogoFavorito(),
      );

  @override
  State<DialogoFavorito> createState() => _DialogoFavoritoState();
}

class _DialogoFavoritoState extends State<DialogoFavorito> {
  final _producto = TextEditingController();
  final _tienda = TextEditingController();
  final _precio = TextEditingController();

  @override
  void dispose() {
    _producto.dispose();
    _tienda.dispose();
    _precio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Guardar favorito'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('favorito-producto'),
            controller: _producto,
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
            key: const Key('favorito-tienda'),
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
          const SizedBox(height: 12),
          TextField(
            key: const Key('favorito-precio'),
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
          key: const Key('favorito-guardar'),
          onPressed: () => Navigator.pop<DatosFavorito>(context, (
            producto: _producto.text,
            tienda: _tienda.text,
            precio: _precio.text,
          )),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
