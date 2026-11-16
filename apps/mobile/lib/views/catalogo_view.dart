import 'package:flutter/material.dart';

import '../models/producto.dart';
import '../viewmodels/productos_view_model.dart';

/// Pantalla que muestra el catálogo de productos guardado en Cloud Firestore,
/// botón para agregar productos (sujeto a las reglas de seguridad)
/// y botón para cerrar sesión.
class CatalogoView extends StatefulWidget {
  final ProductosViewModel viewModel;
  final VoidCallback onCerrarSesion;
  final Widget? busquedaWidget;

  const CatalogoView({
    super.key,
    required this.viewModel,
    required this.onCerrarSesion,
    this.busquedaWidget,
  });

  @override
  State<CatalogoView> createState() => _CatalogoViewState();
}

class _CatalogoViewState extends State<CatalogoView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.cargar();
  }

  void _abrirModalNuevoProducto(BuildContext context) {
    final nombreCtrl = TextEditingController();
    final precioCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var tipoSeleccionado = TipoProducto.electronica;
    var disponible = true;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Nuevo producto',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'El precio se escribe en pesos, por ejemplo 12.50.',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: precioCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Precio (MXN)',
                        prefixText: '\$ ',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<TipoProducto>(
                      value: tipoSeleccionado,
                      decoration: const InputDecoration(
                        labelText: 'Tipo',
                        border: OutlineInputBorder(),
                      ),
                      items: TipoProducto.values.map((tipo) {
                        return DropdownMenuItem(
                          value: tipo,
                          child: Text(tipo.json),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => tipoSeleccionado = val);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      title: const Text('Disponible para pedir'),
                      value: disponible,
                      onChanged: (val) {
                        setModalState(() => disponible = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final nombre = nombreCtrl.text.trim();
                            final precioPesos =
                                double.tryParse(precioCtrl.text.trim()) ?? 0.0;
                            final precioCentavos =
                                (precioPesos * 100).round();

                            Navigator.of(ctx).pop();

                            final ok = await widget.viewModel.crear(
                              nombre: nombre,
                              precioCentavos: precioCentavos,
                              descripcion: descCtrl.text.trim(),
                              tipo: tipoSeleccionado,
                            );

                            if (!context.mounted) return;

                            if (ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Producto agregado'),
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.red.shade900,
                                  duration: const Duration(seconds: 5),
                                  content: Text(widget.viewModel.error),
                                ),
                              );
                            }
                          },
                          child: const Text('Guardar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo Cazaofertas'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.exit_to_app),
            onPressed: widget.onCerrarSesion,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirModalNuevoProducto(context),
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          if (widget.viewModel.cargando && widget.viewModel.productos.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (widget.viewModel.productos.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_outlined,
                      size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('No hay productos en el catálogo.'),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recargar'),
                    onPressed: widget.viewModel.cargar,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: widget.viewModel.cargar,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.viewModel.productos.length,
              itemBuilder: (context, index) {
                final producto = widget.viewModel.productos[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.sell),
                    ),
                    title: Text(
                      producto.nombre,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '\$${(producto.precioCentavos / 100).toStringAsFixed(2)} MXN - ${producto.tipo.json}',
                    ),
                    trailing: Chip(
                      label: Text(
                        producto.disponible ? 'Disponible' : 'Agotado',
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: producto.disponible
                          ? Colors.green.shade50
                          : Colors.grey.shade200,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
