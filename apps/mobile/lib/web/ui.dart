// Widgets base del port: reflejan las clases de css/componentes.css.

import 'package:flutter/material.dart';

import 'datos.dart';
import 'identidad.dart';

IconData iconoDe(String nombre) {
  switch (nombre) {
    case 'search':
      return Icons.search_rounded;
    case 'heart':
      return Icons.favorite_border_rounded;
    case 'bell':
      return Icons.notifications_none_rounded;
    case 'user':
      return Icons.person_outline_rounded;
    case 'x':
      return Icons.close_rounded;
    case 'flecha':
      return Icons.arrow_forward_rounded;
    case 'tag':
      return Icons.sell_outlined;
    case 'package':
      return Icons.inventory_2_outlined;
    case 'bag':
      return Icons.shopping_bag_outlined;
    case 'cart':
      return Icons.shopping_cart_outlined;
    case 'store':
      return Icons.storefront_outlined;
    case 'share':
      return Icons.ios_share_rounded;
    case 'salir':
      return Icons.logout_rounded;
    case 'privacidad':
      return Icons.privacy_tip_outlined;
    case 'rayo':
      return Icons.bolt_rounded;
    default:
      return Icons.sell_outlined;
  }
}

/// .seccion-cab
class SeccionCab extends StatelessWidget {
  const SeccionCab({super.key, required this.titulo, this.dato, this.estilo});

  final String titulo;
  final String? dato;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 9),
      child: Row(
        children: [
          Expanded(child: Text(titulo, style: estilo ?? Caza.seccion)),
          if (dato != null && dato!.isNotEmpty) Text(dato!, style: Caza.dato),
        ],
      ),
    );
  }
}

/// .btn — amarillo, fantasma, bloque y sm.
enum TipoBoton { amarillo, fantasma }

class CazaBoton extends StatelessWidget {
  const CazaBoton({
    super.key,
    required this.texto,
    this.alTocar,
    this.tipo = TipoBoton.amarillo,
    this.icono,
    this.sm = false,
    this.bloque = false,
    this.cargando = false,
  });

  final String texto;
  final VoidCallback? alTocar;
  final TipoBoton tipo;
  final IconData? icono;
  final bool sm;
  final bool bloque;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final esFantasma = tipo == TipoBoton.fantasma;
    final alto = sm ? 34.0 : 42.0;
    return Material(
      color: esFantasma ? Caza.tarjeta : Caza.amarillo,
      borderRadius: BorderRadius.circular(Caza.r),
      child: InkWell(
        onTap: cargando ? null : alTocar,
        borderRadius: BorderRadius.circular(Caza.r),
        child: Container(
          height: alto,
          width: bloque ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: sm ? 12 : 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Caza.r),
            border:
                esFantasma ? Border.all(color: Caza.linea, width: 1.5) : null,
            boxShadow: esFantasma
                ? null
                : const [
                    BoxShadow(color: Caza.amarilloHondo, offset: Offset(0, 2))
                  ],
          ),
          child: Row(
            mainAxisSize: bloque ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (cargando)
                const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Caza.tinta),
                )
              else if (icono != null)
                Icon(icono, size: sm ? 15 : 16, color: Caza.tinta),
              if (cargando || icono != null) const SizedBox(width: 7),
              Text(
                texto,
                style: TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: sm ? 12 : 13.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: Caza.tinta,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Imagen de producto con shimmer y respaldo (js/componentes.js).
class ImagenProducto extends StatelessWidget {
  const ImagenProducto({
    super.key,
    required this.src,
    this.ajuste = BoxFit.cover,
    this.radio,
  });

  final String src;
  final BoxFit ajuste;
  final double? radio;

  @override
  Widget build(BuildContext context) {
    if (src.isEmpty) {
      return Container(
        color: Caza.arena,
        alignment: Alignment.center,
        child: const Icon(Icons.sell_outlined, size: 22, color: Caza.muted),
      );
    }
    return Image.network(
      src,
      fit: ajuste,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progreso) {
        if (progreso == null) return child;
        return Container(color: Caza.arena);
      },
      errorBuilder: (context, error, stack) => Container(
        color: Caza.arena,
        alignment: Alignment.center,
        child: const Icon(Icons.sell_outlined, size: 22, color: Caza.muted),
      ),
    );
  }
}

/// .card del grid de productos.
class TarjetaProducto extends StatelessWidget {
  const TarjetaProducto({
    super.key,
    required this.producto,
    required this.guardado,
    required this.alAbrir,
    required this.alGuardar,
  });

  final Producto producto;
  final bool guardado;
  final VoidCallback alAbrir;
  final VoidCallback alGuardar;

  @override
  Widget build(BuildContext context) {
    final mejor = producto.mejor;
    final tienda = mejor.t;
    final ahorro = producto.ahorroPct;
    final tiendas = producto.ordenadas.take(3).toList();
    return Material(
      color: Caza.tarjeta,
      borderRadius: BorderRadius.circular(Caza.r),
      child: InkWell(
        onTap: alAbrir,
        borderRadius: BorderRadius.circular(Caza.r),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Caza.r),
            border: Border.all(color: Caza.linea, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ImagenProducto(src: producto.img),
                    if (ahorro > 0)
                      Positioned(
                        top: 7,
                        left: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: Caza.amarillo,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '−$ahorro%',
                            style: const TextStyle(
                              fontFamily: Caza.ui,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              color: Caza.tinta,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 7,
                      right: 7,
                      child: GestureDetector(
                        onTap: alGuardar,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: guardado
                                ? Caza.amarillo
                                : const Color(0xF0FFFFFF),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x2E1C1B18),
                                  blurRadius: 3,
                                  offset: Offset(0, 1)),
                            ],
                          ),
                          child: Icon(
                            guardado
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 15,
                            color: Caza.ciruela,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        producto.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Caza.cardNombre,
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 6,
                          children: [
                            Text(Formato.pesos(mejor.precio),
                                style: Caza.cardPrecio),
                            Text(
                              [tienda]
                                  .map((t) => _nombreTienda(context, t))
                                  .first,
                              style: const TextStyle(
                                  fontFamily: Caza.ui,
                                  fontSize: 11.5,
                                  color: Caza.muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          for (final o in tiendas)
                            Container(
                              width: 17,
                              height: 17,
                              margin: const EdgeInsets.only(right: 3),
                              decoration: BoxDecoration(
                                color: Caza.arena,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Icon(
                                iconoDe(_iconoTienda(context, o.t)),
                                size: 10,
                                color: Caza.muted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _nombreTienda(BuildContext context, String clave) {
    final estado = TiendasDe.of(context);
    return estado.tiendas[clave]?.nombre ?? clave;
  }

  String _iconoTienda(BuildContext context, String clave) {
    final estado = TiendasDe.of(context);
    return estado.tiendas[clave]?.icono ?? 'tag';
  }
}

/// .fila de listas (guardados y alertas).
class FilaLista extends StatelessWidget {
  const FilaLista({super.key, required this.hijo});

  final Widget hijo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Caza.tarjeta,
        borderRadius: BorderRadius.circular(Caza.r),
        border: Border.all(color: Caza.linea, width: 1.5),
      ),
      child: hijo,
    );
  }
}

/// .vacio
class Vacio extends StatelessWidget {
  const Vacio(
      {super.key, required this.icono, required this.texto, this.accion});

  final String icono;
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 46, 26, 80),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Caza.arena,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(iconoDe(icono), size: 24, color: Caza.muted),
          ),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: Caza.ui,
                fontSize: 13,
                color: Caza.muted,
                height: 1.5),
          ),
          if (accion != null) ...[const SizedBox(height: 14), accion!],
        ],
      ),
    );
  }
}

/// .etiqueta
class Etiqueta extends StatelessWidget {
  const Etiqueta({super.key, required this.texto, this.alcanzado = false});

  final String texto;
  final bool alcanzado;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: alcanzado ? Caza.amarillo : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        border: alcanzado ? null : Border.all(color: Caza.linea),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontFamily: Caza.ui,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: alcanzado ? Caza.tinta : Caza.muted,
        ),
      ),
    );
  }
}

/// .interruptor
class Interruptor extends StatelessWidget {
  const Interruptor({super.key, required this.activo, required this.alTocar});

  final bool activo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: alTocar,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Caza.raya,
        width: 38,
        height: 21,
        padding: const EdgeInsets.all(3),
        alignment: activo ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: activo ? Caza.tinta : Caza.linea,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Container(
          width: 15,
          height: 15,
          decoration: BoxDecoration(
            color: activo ? Caza.amarillo : Colors.white,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                  color: Color(0x381C1B18),
                  blurRadius: 2,
                  offset: Offset(0, 1)),
            ],
          ),
        ),
      ),
    );
  }
}

/// .icono-mini
class IconoMini extends StatelessWidget {
  const IconoMini(
      {super.key, required this.icono, required this.alTocar, this.etiqueta});

  final String icono;
  final VoidCallback alTocar;
  final String? etiqueta;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: alTocar,
      tooltip: etiqueta,
      visualDensity: VisualDensity.compact,
      iconSize: 15,
      color: Caza.tinta,
      icon: Icon(iconoDe(icono)),
    );
  }
}

/// Acceso al estado desde los widgets (equivalente a App.estado en la web).
class TiendasDe extends InheritedNotifier<CazaEstado> {
  const TiendasDe({super.key, required CazaEstado estado, required super.child})
      : super(notifier: estado);

  static CazaEstado of(BuildContext context) {
    final d = context.dependOnInheritedWidgetOfExactType<TiendasDe>();
    return d!.notifier!;
  }
}
