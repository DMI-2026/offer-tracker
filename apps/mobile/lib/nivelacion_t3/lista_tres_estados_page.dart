// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../diseno/tema_app.dart';
import 'oferta_nivelacion.dart';
import 'repositorio_ofertas_falso.dart';
import 'resultado.dart';

// IA: Pantalla propuesta con ChatGPT, revisada y adaptada al estilo de Cazaofertas.
class ListaTresEstadosPage extends StatefulWidget {
  const ListaTresEstadosPage({
    super.key,
    required this.repositorio,
  });

  final RepositorioOfertasFalso repositorio;

  @override
  State<ListaTresEstadosPage> createState() => _ListaTresEstadosPageState();
}

class _ListaTresEstadosPageState extends State<ListaTresEstadosPage> {
  Resultado<List<OfertaNivelacion>> _resultado = const Cargando();

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _resultado = const Cargando());

    try {
      final ofertas = await widget.repositorio.obtener();
      if (!mounted) return;
      setState(() => _resultado = Exito(ofertas));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _resultado = const Error(
          'Esta pantalla demuestra el estado de error: el primer intento falla a propósito. Toca «Reintentar» para ver las ofertas.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ofertas recomendadas')),
      body: SafeArea(
        top: false,
        child: switch (_resultado) {
          Cargando() => const _VistaCargando(),
          Exito(datos: final ofertas) => _ListaOfertas(ofertas: ofertas),
          Error(mensaje: final mensaje) => _VistaError(
              mensaje: mensaje,
              alReintentar: _cargar,
            ),
        },
      ),
    );
  }
}

class _VistaCargando extends StatelessWidget {
  const _VistaCargando();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Buscando las mejores ofertas...'),
        ],
      ),
    );
  }
}

class _ListaOfertas extends StatelessWidget {
  const _ListaOfertas({required this.ofertas});

  final List<OfertaNivelacion> ofertas;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      itemCount: ofertas.length,
      itemBuilder: (context, indice) {
        final oferta = ofertas[indice];
        return Card(
          key: ValueKey(oferta.producto),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color:
                        indice == 0 ? ColoresApp.lima : const Color(0xFFE8EEF3),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.local_offer_rounded,
                    color: ColoresApp.verdeOscuro,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        oferta.producto,
                        style: const TextStyle(
                          color: ColoresApp.tinta,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        oferta.tienda,
                        style: const TextStyle(color: ColoresApp.gris),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  oferta.precio,
                  style: const TextStyle(
                    color: ColoresApp.verdeOscuro,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VistaError extends StatelessWidget {
  const _VistaError({
    required this.mensaje,
    required this.alReintentar,
  });

  final String mensaje;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: ColoresApp.verdeOscuro,
            ),
            const SizedBox(height: 18),
            Text(
              'Algo salió mal',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(mensaje, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: alReintentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
