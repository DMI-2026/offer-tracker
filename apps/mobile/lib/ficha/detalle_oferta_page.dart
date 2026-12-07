import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../busqueda/repositorio_productos.dart';
import '../diseno/tema_app.dart';
import '../favoritos/favoritos_controller.dart';

/// Ficha de una oferta: transición Hero desde la tarjeta, las otras ofertas de
/// la misma búsqueda (cada una con su producto, resaltando la más barata) e
/// histórico de precios solo cuando hay datos reales.
class DetalleOfertaPage extends StatefulWidget {
  const DetalleOfertaPage({
    super.key,
    required this.oferta,
    required this.ofertas,
    this.consulta = '',
    this.favoritos,
    this.historial,
    this.onReportar,
  });

  final Oferta oferta;
  final List<Oferta> ofertas;

  /// Término que buscó el usuario.
  final String consulta;
  final FavoritosController? favoritos;

  /// Abre Reportes con esta oferta. Sin él no se muestra el botón.
  final VoidCallback? onReportar;

  /// Precios registrados de esta oferta, del más viejo al más nuevo, en
  /// centavos. Sin al menos dos puntos no se dibuja la gráfica.
  final List<int>? historial;

  @override
  State<DetalleOfertaPage> createState() => _DetalleOfertaPageState();

  static String etiquetaHero(Oferta oferta) =>
      'oferta-${oferta.tienda}-${oferta.precioCentavos}';
}

class _DetalleOfertaPageState extends State<DetalleOfertaPage> {
  /// Producto con el que se guarda el favorito (#108).
  String get _producto => widget.oferta.productoO(widget.consulta);

  String _pesos(int centavos) =>
      '${(centavos / 100).toStringAsFixed(2)} ${widget.oferta.moneda}';

  @override
  Widget build(BuildContext context) {
    final oferta = widget.oferta;
    final puntos = widget.historial ?? const <int>[];
    final conHistorial = puntos.length >= 2;
    final ofertas = widget.ofertas;
    final masBarata = ofertas.isEmpty
        ? null
        : ofertas.reduce((a, b) => b.precioCentavos < a.precioCentavos ? b : a);
    final termino = widget.consulta.trim();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            actions: [
              if (widget.favoritos != null && _producto.isNotEmpty)
                ListenableBuilder(
                  listenable: widget.favoritos!,
                  builder: (context, _) {
                    final activo = widget.favoritos!.esFavorito(
                      producto: _producto,
                      productoAnterior: termino,
                      tienda: oferta.tienda,
                    );
                    return IconButton(
                      key: const Key('detalle-favorito'),
                      tooltip: activo
                          ? 'Quitar de favoritos'
                          : 'Guardar en favoritos',
                      onPressed: () async {
                        final res = await widget.favoritos!.alternar(
                          producto: _producto,
                          productoAnterior: termino,
                          tienda: oferta.tienda,
                          precioCentavos: oferta.precioCentavos,
                          moneda: oferta.moneda,
                        );
                        if (!context.mounted) return;
                        final texto = switch (res) {
                          true => 'Guardado en tus favoritos.',
                          false => 'Quitado de tus favoritos.',
                          null => 'No pudimos actualizar tus favoritos.',
                        };
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(texto)));
                      },
                      icon: Icon(
                        activo
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: activo ? const Color(0xFFE35168) : Colors.white,
                      ),
                    );
                  },
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: DetalleOfertaPage.etiquetaHero(oferta),
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [ColoresApp.verdeOscuro, ColoresApp.verde],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  // FittedBox: durante el vuelo del Hero desde la tarjeta (54 dp)
                  // el contenido no se desborda.
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.insights,
                            size: 56,
                            color: ColoresApp.lima,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            oferta.tienda,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _pesos(oferta.precioCentavos),
                            style: const TextStyle(
                              color: ColoresApp.lima,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList.list(
              children: [
                Text(
                  termino.isEmpty
                      ? 'Otras ofertas'
                      : 'Otras ofertas para «$termino»',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                ...ofertas.map((ofertaActual) {
                  // Se resalta la de menor precio, no la que se tocó.
                  final mejor = identical(ofertaActual, masBarata);
                  return Card(
                    key: mejor ? const Key('detalle-mas-barata') : null,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            mejor ? ColoresApp.lima : const Color(0xFFE8EEF3),
                        child: Text(
                          ofertaActual.tienda[0].toUpperCase(),
                          style: const TextStyle(
                            color: ColoresApp.tinta,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      title: Text(ofertaActual.tienda),
                      // Una búsqueda trae productos distintos: cada fila dice
                      // cuál es para no compararlos como si fueran el mismo.
                      subtitle: ofertaActual.nombre.isEmpty
                          ? null
                          : Text(ofertaActual.nombre),
                      trailing: Text(
                        _pesos(ofertaActual.precioCentavos),
                        style: TextStyle(
                          color: mejor
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  );
                }),
                // Sin historial real la sección no se muestra (#108).
                if (conHistorial) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Historial de precios',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mínimo ${_pesos(puntos.reduce(math.min))} y máximo '
                    '${_pesos(puntos.reduce(math.max))} en '
                    '${puntos.length} registros.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('detalle-grafico'),
                    height: 170,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: _GraficoPrecios(puntos: puntos),
                  ),
                ],
                if (widget.onReportar != null) ...[
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    key: const Key('detalle-reportar'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onReportar!();
                    },
                    icon: const Icon(Icons.add_location_alt_rounded),
                    label: const Text('Reportar esta oferta'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GraficoPrecios extends StatefulWidget {
  const _GraficoPrecios({required this.puntos});

  final List<int> puntos;

  @override
  State<_GraficoPrecios> createState() => _GraficoPreciosState();
}

class _GraficoPreciosState extends State<_GraficoPrecios>
    with SingleTickerProviderStateMixin {
  late final AnimationController _control;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _control,
      builder: (context, _) => CustomPaint(
        painter: _LineaPainter(
          puntos: widget.puntos,
          progreso: Curves.easeOutCubic.transform(_control.value),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _LineaPainter extends CustomPainter {
  _LineaPainter({required this.puntos, required this.progreso});

  final List<int> puntos;
  final double progreso;

  @override
  void paint(Canvas canvas, Size size) {
    final min = puntos.reduce(math.min).toDouble();
    final max = puntos.reduce(math.max).toDouble();
    final rango = (max - min) == 0 ? 1.0 : max - min;

    final rejilla = Paint()
      ..color = const Color(0x1A627D98)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rejilla);
    }

    final visibles = math.max(2, (puntos.length * progreso).round());
    final ruta = Path();
    for (var i = 0; i < visibles; i++) {
      final x = (i / (puntos.length - 1)) * size.width;
      final y =
          size.height - ((puntos[i] - min) / rango) * (size.height - 16) - 8;
      if (i == 0) {
        ruta.moveTo(x, y);
      } else {
        ruta.lineTo(x, y);
      }
    }

    final linea = Paint()
      ..color = ColoresApp.verdeOscuro
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(ruta, linea);

    final area = Path.from(ruta)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x55DDF8A6), Color(0x00DDF8A6)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  @override
  bool shouldRepaint(_LineaPainter old) =>
      old.progreso != progreso || old.puntos != puntos;
}
