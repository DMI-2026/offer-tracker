import 'package:flutter/material.dart';

import '../diseno/tema_app.dart';

class FavoritosPage extends StatelessWidget {
  const FavoritosPage({super.key, required this.irABuscar});
  final VoidCallback irABuscar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoritos'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              onPressed: irABuscar,
              tooltip: 'Agregar favorito',
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text('Tus productos, siempre a la vista.',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text(
              'Guarda una búsqueda para revisar su mejor precio después.'),
          const SizedBox(height: 24),
          const _FavoritoCard(
            icono: Icons.headphones_rounded,
            producto: 'Audífonos Bluetooth',
            tienda: 'Mercado Libre',
            precio: r'$450.00',
            cambio: r'Bajó $50 esta semana',
            color: Color(0xFFE8E1FF),
          ),
          const SizedBox(height: 14),
          const _FavoritoCard(
            icono: Icons.videogame_asset_rounded,
            producto: 'Control inalámbrico',
            tienda: 'Amazon',
            precio: r'$899.00',
            cambio: 'Precio estable',
            color: Color(0xFFFFE8CE),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: irABuscar,
            icon: const Icon(Icons.search_rounded),
            label: const Text('Buscar otro producto'),
          ),
        ],
      ),
    );
  }
}

class _FavoritoCard extends StatelessWidget {
  const _FavoritoCard({
    required this.icono,
    required this.producto,
    required this.tienda,
    required this.precio,
    required this.cambio,
    required this.color,
  });
  final IconData icono;
  final String producto;
  final String tienda;
  final String precio;
  final String cambio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            width: 70,
            height: 78,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icono, color: ColoresApp.tinta, size: 34),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(producto,
                  style: const TextStyle(
                    color: ColoresApp.tinta,
                    fontWeight: FontWeight.w800,
                  )),
              const SizedBox(height: 3),
              Text(tienda,
                  style: const TextStyle(color: ColoresApp.gris, fontSize: 12)),
              const SizedBox(height: 10),
              Text(cambio,
                  style: const TextStyle(
                    color: ColoresApp.verdeOscuro,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  )),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            IconButton(
              onPressed: () {},
              icon:
                  const Icon(Icons.favorite_rounded, color: Color(0xFFE35168)),
            ),
            Text(precio,
                style: const TextStyle(
                  color: ColoresApp.tinta,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                )),
          ]),
        ]),
      ),
    );
  }
}
