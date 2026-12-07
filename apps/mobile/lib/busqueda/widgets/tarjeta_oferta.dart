import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../repositorio_productos.dart';
import '../../diseno/tema_app.dart';
import '../../favoritos/favoritos_controller.dart';
import '../../ficha/detalle_oferta_page.dart';
import '../../navegacion/acciones_navegacion.dart';
import '../../reportes/borrador_reporte.dart';

class _InicialOferta extends StatelessWidget {
  const _InicialOferta({required this.inicial, required this.mejor});

  final String inicial;
  final bool mejor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: mejor ? ColoresApp.lima : const Color(0xFFE8EEF3),
        borderRadius: BorderRadius.circular(17),
      ),
      alignment: Alignment.center,
      child: Text(
        inicial.toUpperCase(),
        style: const TextStyle(
          color: ColoresApp.tinta,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class TarjetaOferta extends StatelessWidget {
  const TarjetaOferta({
    super.key,
    required this.consulta,
    required this.oferta,
    required this.ofertas,
    required this.mejor,
    this.favoritos,
  });

  final String consulta;
  final Oferta oferta;
  final List<Oferta> ofertas;
  final bool mejor;
  final FavoritosController? favoritos;

  /// El favorito guarda el producto de la oferta (antes, el término buscado).
  String get _producto => oferta.productoO(consulta);

  /// Favoritos guardados antes con el término buscado se siguen reconociendo.
  String get _productoAnterior => consulta;

  Future<void> _alternarFavorito(BuildContext context) async {
    final ctrl = favoritos;
    if (ctrl == null) return;
    HapticFeedback.selectionClick();
    final resultado = await ctrl.alternar(
      producto: _producto,
      productoAnterior: _productoAnterior,
      tienda: oferta.tienda,
      precioCentavos: oferta.precioCentavos,
      moneda: oferta.moneda,
    );
    if (!context.mounted) return;
    final texto = switch (resultado) {
      true => 'Guardado en tus favoritos.',
      false => 'Quitado de tus favoritos.',
      null => 'No pudimos actualizar tus favoritos.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final fecha = oferta.actualizadoEn.toLocal();
    String dos(int n) => n.toString().padLeft(2, '0');
    final actualizado =
        '${dos(fecha.day)}/${dos(fecha.month)}/${fecha.year} ${dos(fecha.hour)}:${dos(fecha.minute)}';
    final inicial = oferta.tienda.trim().isEmpty ? '?' : oferta.tienda[0];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            // La ficha vive en el Navigator raíz, fuera de AppShell: la acción
            // de reportar se toma de aquí, donde sí se alcanza.
            final reportar =
                AccionesNavegacion.maybeOf(context)?.reportarOferta;
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => DetalleOfertaPage(
                  oferta: oferta,
                  ofertas: ofertas,
                  consulta: consulta,
                  favoritos: favoritos,
                  onReportar: reportar == null
                      ? null
                      : () => reportar(
                            BorradorReporte.desdeOferta(
                              oferta,
                              termino: consulta,
                            ),
                          ),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Hero(
                  tag: DetalleOfertaPage.etiquetaHero(oferta),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: oferta.img.isNotEmpty
                        ? Image.network(
                            oferta.img,
                            width: 54,
                            height: 54,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _InicialOferta(inicial: inicial, mejor: mejor),
                          )
                        : _InicialOferta(inicial: inicial, mejor: mejor),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              oferta.tienda,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: esquema.onSurface,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (mejor) ...[
                            const SizedBox(width: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: ColoresApp.verdeOscuro,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'MÁS BARATA',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (oferta.nombre.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          oferta.nombre,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontSize: 12.5),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        'Actualizado: $actualizado',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(oferta.precioCentavos / 100).toStringAsFixed(2)} ${oferta.moneda}',
                      style: TextStyle(
                        color: esquema.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (favoritos != null)
                          ListenableBuilder(
                            listenable: favoritos!,
                            builder: (context, _) {
                              final activo = favoritos!.esFavorito(
                                producto: _producto,
                                productoAnterior: _productoAnterior,
                                tienda: oferta.tienda,
                              );
                              return IconButton(
                                key: Key('oferta-fav-${oferta.tienda}'),
                                // Tamaño estándar: 48 dp de área táctil (#53).
                                tooltip: activo
                                    ? 'Quitar de favoritos'
                                    : 'Guardar en favoritos',
                                onPressed: () => _alternarFavorito(context),
                                icon: Icon(
                                  activo
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 20,
                                  color: activo
                                      ? const Color(0xFFE35168)
                                      : esquema.primary,
                                ),
                              );
                            },
                          ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: esquema.primary,
                          size: 18,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
