// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/formato.dart';
import '../core/validacion.dart';
import '../diseno/tema_app.dart';
import 'alerta_guardada.dart';
import 'alertas_controller.dart';
import 'repositorio_alertas.dart';

/// Búsquedas guardadas y alertas de precio con alta, edición, pausa y baja en
/// la nube, restringidas al usuario autenticado.
class AlertasPage extends StatefulWidget {
  const AlertasPage({super.key, required this.uid, this.controller});

  final String uid;
  final AlertasController? controller;

  @override
  State<AlertasPage> createState() => _AlertasPageState();
}

class _AlertasPageState extends State<AlertasPage> {
  late final AlertasController _controller;
  late final bool _propio;

  @override
  void initState() {
    super.initState();
    _propio = widget.controller == null;
    _controller = widget.controller ??
        AlertasController(
          repositorio: FirestoreAlertasRepository(),
          uid: widget.uid,
        );
    _controller.cargar();
  }

  @override
  void dispose() {
    if (_propio) _controller.dispose();
    super.dispose();
  }

  String _pesos(int centavos) => FormatoPrecio.pesos(centavos);

  Future<void> _formulario({AlertaGuardada? alerta}) async {
    final termino = TextEditingController(text: alerta?.termino ?? '');
    final precio = TextEditingController(
      text: alerta?.objetivoCentavos.toString() ?? '',
    );
    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(alerta == null ? 'Nueva alerta' : 'Editar alerta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('alerta-termino'),
              controller: termino,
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
              controller: precio,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: const InputDecoration(
                labelText: 'Precio objetivo en centavos',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('alerta-guardar'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final terminoTexto = termino.text;
    final precioTexto = precio.text;
    final error = AlertasController.validar(
      termino: terminoTexto,
      precio: precioTexto,
    );
    final centavos = Validadores.precioDesdeTexto(precioTexto);
    termino.dispose();
    precio.dispose();
    if (resultado != true) return;
    if (error.isNotEmpty || centavos == null) {
      _aviso(error.isEmpty ? 'Escribe un precio objetivo válido.' : error);
      return;
    }
    final ok = alerta == null
        ? await _controller.crear(
            termino: terminoTexto,
            objetivoCentavos: centavos,
          )
        : await _controller.actualizar(
            alerta.copiarCon(termino: terminoTexto, objetivoCentavos: centavos),
          );
    HapticFeedback.selectionClick();
    if (mounted) _aviso(ok ? 'Alerta guardada.' : 'No se pudo guardar.');
  }

  Future<void> _borrar(AlertaGuardada alerta) async {
    final confirmo = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar alerta?'),
        content: Text('Se borrará "${alerta.termino}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmo != true) return;
    final ok = await _controller.borrar(alerta.id);
    if (mounted) _aviso(ok ? 'Alerta borrada.' : 'No se pudo borrar.');
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      floatingActionButton: FloatingActionButton(
        key: const Key('alerta-nueva'),
        onPressed: () => _formulario(),
        child: const Icon(Icons.add_rounded),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final activas = _controller.alertas.where((a) => a.activa).length;
          // Lista perezosa: solo se construyen las tarjetas visibles.
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                sliver: SliverList.list(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$activas alertas activas',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Guardamos tus búsquedas y te avisamos cuando bajen.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          const CircleAvatar(
                            radius: 28,
                            backgroundColor: ColoresApp.lima,
                            child: Icon(
                              Icons.notifications_active_rounded,
                              color: ColoresApp.tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text('Siguiendo',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 14),
                    if (_controller.cargando && _controller.alertas.isEmpty)
                      const Center(child: CircularProgressIndicator())
                    else if (_controller.error != null &&
                        _controller.alertas.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.cloud_off_rounded,
                              size: 38,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _controller.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              key: const Key('alertas-reintentar'),
                              onPressed: _controller.cargar,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    else if (_controller.alertas.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('Aún no tienes alertas. Usa el botón +.'),
                        ),
                      )
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: _controller.alertas.length,
                  itemBuilder: (context, indice) {
                    final alerta = _controller.alertas[indice];
                    return Card(
                      key: Key('alerta-${alerta.id}'),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    alerta.termino,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Switch(
                                  key: Key('alerta-activa-${alerta.id}'),
                                  value: alerta.activa,
                                  onChanged: (valor) async {
                                    final ok = await _controller.actualizar(
                                      alerta.copiarCon(activa: valor),
                                    );
                                    if (!mounted) return;
                                    if (!ok) {
                                      _aviso(
                                        _controller.error ??
                                            'No se pudo actualizar la alerta.',
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  key: Key('alerta-editar-${alerta.id}'),
                                  tooltip: 'Editar',
                                  onPressed: () => _formulario(alerta: alerta),
                                  icon: const Icon(Icons.edit_rounded),
                                ),
                                IconButton(
                                  key: Key('alerta-borrar-${alerta.id}'),
                                  tooltip: 'Borrar',
                                  onPressed: () => _borrar(alerta),
                                  icon:
                                      const Icon(Icons.delete_outline_rounded),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                                'Objetivo: ${_pesos(alerta.objetivoCentavos)}'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                sliver: SliverList.list(
                  children: [
                    if (_controller.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _controller.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
