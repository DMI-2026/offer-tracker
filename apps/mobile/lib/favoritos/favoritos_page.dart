// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/formato.dart';
import '../core/validacion.dart';
import '../diseno/tema_app.dart';
import 'favorito_guardado.dart';
import 'favoritos_controller.dart';
import 'repositorio_favoritos.dart';

class FavoritosPage extends StatefulWidget {
  const FavoritosPage({
    super.key,
    required this.irABuscar,
    this.uid = '',
    this.controller,
    this.irABuscarTermino,
  });

  final VoidCallback irABuscar;
  final String uid;
  final FavoritosController? controller;
  final ValueChanged<String>? irABuscarTermino;

  @override
  State<FavoritosPage> createState() => _FavoritosPageState();
}

class _FavoritosPageState extends State<FavoritosPage> {
  late final FavoritosController _controller;
  late final bool _propio;

  @override
  void initState() {
    super.initState();
    _propio = widget.controller == null;
    _controller = widget.controller ??
        FavoritosController(
          repositorio: RepositorioFavoritosMemoria(),
          uid: widget.uid,
        );
    if (_propio ||
        (!_controller.cargando &&
            _controller.favoritos.isEmpty &&
            _controller.error == null)) {
      _controller.cargar();
    }
  }

  @override
  void dispose() {
    if (_propio) _controller.dispose();
    super.dispose();
  }

  String _pesos(int centavos, String moneda) =>
      '${FormatoPrecio.pesos(centavos)} $moneda';

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _nuevoFavorito() async {
    final producto = TextEditingController();
    final tienda = TextEditingController();
    final precio = TextEditingController();
    final confirmo = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Guardar favorito'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('favorito-producto'),
              controller: producto,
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
              controller: tienda,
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
              controller: precio,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: const InputDecoration(
                labelText: 'Precio en centavos',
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
            key: const Key('favorito-guardar'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final productoTexto = producto.text;
    final tiendaTexto = tienda.text;
    final precioTexto = precio.text;
    final error = FavoritosController.validar(
      producto: productoTexto,
      tienda: tiendaTexto,
      precio: precioTexto,
    );
    final centavos = Validadores.precioDesdeTexto(precioTexto);
    producto.dispose();
    tienda.dispose();
    precio.dispose();
    if (confirmo != true) return;
    if (error.isNotEmpty || centavos == null) {
      _aviso(error.isEmpty ? 'Escribe un precio válido.' : error);
      return;
    }
    final ok = await _controller.guardar(
      producto: productoTexto,
      tienda: tiendaTexto,
      precioCentavos: centavos,
    );
    HapticFeedback.selectionClick();
    if (mounted) {
      _aviso(ok ? 'Favorito guardado.' : 'No se pudo guardar el favorito.');
    }
  }

  Future<void> _confirmarQuitar(FavoritoGuardado favorito) async {
    final confirmo = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Quitar de favoritos?'),
        content: Text(
          'Se quitará "${favorito.producto}" (${favorito.tienda}) de tu lista.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('favorito-confirmar-quitar'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (confirmo != true) return;
    final ok = await _controller.eliminar(favorito.id);
    if (mounted) {
      _aviso(ok ? 'Favorito eliminado.' : 'No se pudo quitar el favorito.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoritos'),
        actions: [
          IconButton(
            key: const Key('favorito-recargar'),
            tooltip: 'Recargar favoritos',
            onPressed: _controller.cargar,
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              key: const Key('favorito-nuevo'),
              onPressed: _nuevoFavorito,
              tooltip: 'Agregar favorito',
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.cargando && _controller.favoritos.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('Cargando tus favoritos…'),
                ],
              ),
            );
          }

          if (_controller.error != null && _controller.favoritos.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .errorContainer
                            .withValues(alpha: .45),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.cloud_off_rounded,
                        size: 34,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'No pudimos cargar tus favoritos',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(_controller.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      key: const Key('favoritos-reintentar'),
                      onPressed: _controller.cargar,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (_controller.favoritos.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE2F3ED),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border_rounded,
                        color: ColoresApp.verdeOscuro,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Aún no tienes favoritos guardados.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Toca el corazón en una oferta o usa el botón + para guardar productos.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const Key('favoritos-explorar'),
                      onPressed: widget.irABuscar,
                      icon: const Icon(Icons.search_rounded),
                      label: const Text('Buscar productos'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _controller.cargar,
            // Lista perezosa: solo se construyen las tarjetas visibles.
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        'Tus productos, siempre a la vista.',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_controller.favoritos.length} guardado(s) en tu cuenta para consultar desde cualquier dispositivo.',
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.builder(
                    itemCount: _controller.favoritos.length,
                    itemBuilder: (context, indice) {
                      final favorito = _controller.favoritos[indice];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _FavoritoCard(
                          favorito: favorito,
                          precioTexto: _pesos(
                            favorito.precioCentavos,
                            favorito.moneda,
                          ),
                          onAbrir: () {
                            if (widget.irABuscarTermino != null) {
                              widget.irABuscarTermino!(favorito.producto);
                            } else {
                              widget.irABuscar();
                            }
                          },
                          onQuitar: () => _confirmarQuitar(favorito),
                        ),
                      );
                    },
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverList.list(
                    children: [
                      if (_controller.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _controller.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: widget.irABuscar,
                        icon: const Icon(Icons.search_rounded),
                        label: const Text('Buscar otro producto'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FavoritoCard extends StatelessWidget {
  const _FavoritoCard({
    required this.favorito,
    required this.precioTexto,
    required this.onAbrir,
    required this.onQuitar,
  });

  final FavoritoGuardado favorito;
  final String precioTexto;
  final VoidCallback onAbrir;
  final VoidCallback onQuitar;

  static const _paleta = [
    Color(0xFFE8E1FF),
    Color(0xFFDDF4EF),
    Color(0xFFFFE8CE),
    Color(0xFFFFDFE7),
  ];

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final colorIcono =
        _paleta[favorito.producto.hashCode.abs() % _paleta.length];

    return Card(
      key: Key('favorito-${favorito.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onAbrir,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 72,
                decoration: BoxDecoration(
                  color: colorIcono,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.local_offer_rounded,
                  color: ColoresApp.tinta,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      favorito.producto,
                      style: TextStyle(
                        color: esquema.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      favorito.tienda,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Toca para comparar hoy',
                      style: TextStyle(
                        color: esquema.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    key: Key('favorito-quitar-${favorito.id}'),
                    tooltip: 'Quitar de favoritos',
                    onPressed: onQuitar,
                    icon: const Icon(
                      Icons.favorite_rounded,
                      color: Color(0xFFE35168),
                    ),
                  ),
                  Text(
                    precioTexto,
                    style: TextStyle(
                      color: esquema.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
