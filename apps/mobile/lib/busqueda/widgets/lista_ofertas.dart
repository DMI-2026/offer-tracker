import 'package:flutter/material.dart';

import '../repositorio_productos.dart';
import '../servicio_cercania.dart';
import '../../diseno/tema_app.dart';
import '../../favoritos/favoritos_controller.dart';
import 'tarjeta_oferta.dart';

class ListaOfertas extends StatelessWidget {
  const ListaOfertas({
    super.key,
    required this.consulta,
    required this.ofertas,
    this.alActualizar,
    this.cercania,
    this.favoritos,
  });
  final String consulta;
  final List<Oferta> ofertas;
  final Future<void> Function()? alActualizar;
  final ServicioCercania? cercania;
  final FavoritosController? favoritos;

  @override
  Widget build(BuildContext context) {
    final minimoPrecio =
        ofertas.map((o) => o.precioCentavos).reduce((a, b) => a < b ? a : b);
    final hayEjemplo = ofertas.any((o) => o.ejemplo);

    final lista = ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: ofertas.length + 1 + (hayEjemplo ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Ofertas para "$consulta"',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2F3ED),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${ofertas.length} tiendas',
                    style: const TextStyle(
                      color: ColoresApp.verdeOscuro,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        if (i == 1 && hayEjemplo) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: _AvisoEjemplo(),
          );
        }
        final indice = i - 1 - (hayEjemplo ? 1 : 0);
        final oferta = ofertas[indice];
        return TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 300 + indice * 90),
          tween: Tween(begin: 0, end: 1),
          curve: Curves.easeOutCubic,
          builder: (_, valor, child) => Opacity(
            opacity: valor,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - valor)),
              child: child,
            ),
          ),
          child: TarjetaOferta(
            consulta: consulta,
            oferta: oferta,
            ofertas: ofertas,
            mejor: oferta.precioCentavos == minimoPrecio,
            cercania: cercania,
            favoritos: favoritos,
          ),
        );
      },
    );
    if (alActualizar == null) return lista;
    return RefreshIndicator(
      onRefresh: alActualizar!,
      color: ColoresApp.verdeOscuro,
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: lista,
    );
  }
}

class _AvisoEjemplo extends StatelessWidget {
  const _AvisoEjemplo();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: ColoresApp.tinta),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Son datos de ejemplo: el proveedor de precios no está disponible.',
              style: TextStyle(color: ColoresApp.tinta, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
