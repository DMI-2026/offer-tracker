import 'package:flutter/material.dart';

/// Pantalla inicial: busca un producto y muestra la lista de ofertas.
class BusquedaPage extends StatefulWidget {
  const BusquedaPage({super.key});

  @override
  State<BusquedaPage> createState() => _BusquedaPageState();
}

class _BusquedaPageState extends State<BusquedaPage> {
  final TextEditingController _texto = TextEditingController();
  String _consulta = '';

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _buscar(String valor) {
    setState(() => _consulta = valor.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cazaofertas')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _texto,
              decoration: const InputDecoration(
                labelText: 'Producto',
                hintText: 'Ej. audífonos bluetooth',
                border: OutlineInputBorder(),
              ),
              onChanged: _buscar,
            ),
            const SizedBox(height: 16),
            if (_consulta.isEmpty)
              const Text('Escribe un producto para ver dónde está más barato.')
            else
              Text('Ofertas para "$_consulta"'),
          ],
        ),
      ),
    );
  }
}
