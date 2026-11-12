import 'dart:async';

import 'package:flutter/material.dart';
import 'busqueda/repositorio_productos.dart';

class BusquedaPage extends StatefulWidget {
  const BusquedaPage({super.key, required this.repositorio});
  final RepositorioProductos repositorio;

  @override
  State<BusquedaPage> createState() => _BusquedaPageState();
}

class _BusquedaPageState extends State<BusquedaPage> {
  Timer? _espera;
  String _consulta = '';
  Future<List<Oferta>>? _resultados;

  void _editar(String valor) {
    final consulta = valor.trim();
    if (consulta == _consulta) return;
    _espera?.cancel();
    setState(() {
      _consulta = consulta;
      _resultados = null;
    });
    if (consulta.isNotEmpty) {
      _espera = Timer(const Duration(milliseconds: 350), _buscar);
    }
  }

  void _buscar() {
    _espera?.cancel();
    if (_consulta.isEmpty) return;
    setState(() {
      _resultados = widget.repositorio.buscar(_consulta);
    });
  }

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cazaofertas')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              decoration: const InputDecoration(
                  labelText: 'Producto',
                  hintText: 'Ej. audífonos bluetooth',
                  border: OutlineInputBorder()),
              textInputAction: TextInputAction.search,
              onChanged: _editar,
              onSubmitted: (_) => _buscar(),
            ),
            const SizedBox(height: 16),
            if (_consulta.isEmpty)
              const Text('Escribe un producto para ver dónde está más barato.')
            else ...[
              Text('Ofertas para "$_consulta"',
                  style: Theme.of(context).textTheme.titleMedium),
              Expanded(
                  child: FutureBuilder<List<Oferta>>(
                future: _resultados,
                builder: (context, estado) {
                  if (estado.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (estado.hasError) {
                    return Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text(
                          'No se pudieron cargar las ofertas. Revisa tu conexión.'),
                      TextButton(
                          onPressed: _buscar, child: const Text('Reintentar')),
                    ]));
                  }
                  final ofertas = estado.requireData;
                  if (ofertas.isEmpty) {
                    return const Center(
                        child: Text('Sin ofertas para este producto.'));
                  }
                  return ListView.builder(
                      itemCount: ofertas.length,
                      itemBuilder: (context, i) {
                        final oferta = ofertas[i];
                        final fecha = oferta.actualizadoEn.toLocal();
                        String dos(int n) => n.toString().padLeft(2, '0');
                        final actualizado =
                            '${dos(fecha.day)}/${dos(fecha.month)}/${fecha.year} ${dos(fecha.hour)}:${dos(fecha.minute)}';
                        return ListTile(
                            title: Text(oferta.tienda),
                            subtitle: Text('Actualizado: $actualizado'),
                            trailing: Text(
                                '${(oferta.precioCentavos / 100).toStringAsFixed(2)} ${oferta.moneda}'));
                      });
                },
              )),
            ],
          ],
        ),
      ),
    );
  }
}
