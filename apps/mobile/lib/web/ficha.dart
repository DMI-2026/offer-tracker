// Ficha de producto: port de js/app/ficha.js (sheet-panel de la web).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/validacion.dart';
import '../notificaciones/dialogo_avisos.dart';
import '../reportes/widgets/dialogo_telefono.dart';
import 'acceso.dart';
import 'app.dart';
import 'datos.dart';
import 'identidad.dart';
import 'reporte.dart';
import 'servicios.dart';
import 'ui.dart';

class FichaPantalla extends StatefulWidget {
  const FichaPantalla({super.key, required this.producto});

  final Producto producto;

  @override
  State<FichaPantalla> createState() => _FichaPantallaState();
}

class _FichaPantallaState extends State<FichaPantalla> {
  final _objetivo = TextEditingController();

  @override
  void dispose() {
    _objetivo.dispose();
    super.dispose();
  }

  void _aviso(BuildContext context, String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          backgroundColor: Caza.tinta,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  /// O7: pide el número a 10 dígitos, lo valida y abre wa.me con el texto de
  /// la oferta. No lee contactos ni guarda el número.
  Future<void> _enviarPorWhatsApp(
      BuildContext context, Producto producto) async {
    final contacto = ServiciosDeWeb.of(context).contacto;
    final telefono = await DialogoTelefono.mostrar(context);
    if (telefono == null || !context.mounted) return;
    if (!contacto.esTelefonoValido(telefono)) {
      _aviso(context, 'Escribe un número válido de 10 dígitos.');
      return;
    }
    final enviado = await contacto.enviarMensaje(
      telefono: telefono,
      mensaje: textoOferta(producto),
    );
    if (!enviado && context.mounted) {
      _aviso(context, 'No se pudo abrir WhatsApp en este teléfono.');
    }
  }

  /// O10: hoja de compartir del sistema con texto generado por la app.
  Future<void> _compartir(BuildContext context, Producto producto) async {
    final compartir = ServiciosDeWeb.of(context).compartir;
    try {
      await compartir.compartir(
        texto: textoOferta(producto),
        asunto: 'Cazaofertas',
      );
    } catch (_) {
      if (context.mounted) _aviso(context, 'No se pudo compartir la oferta.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final producto = estado.porId(widget.producto.id) ?? widget.producto;
    final mejor = producto.mejor;
    final ahorro = producto.ahorroPct;
    final esReal = producto.esReal;
    final guardado = estado.esFavorito(producto);

    return Scaffold(
      backgroundColor: Caza.papel,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 250,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ImagenProducto(src: producto.img),
                          const Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 70,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x00FBFAF6), Caza.papel],
                                ),
                              ),
                            ),
                          ),
                          if (ahorro > 0)
                            Positioned(
                              top: 14,
                              left: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Caza.amarillo,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Color(0x2E1C1B18),
                                        blurRadius: 8,
                                        offset: Offset(0, 3)),
                                  ],
                                ),
                                child: Text(
                                  '−$ahorro%',
                                  style: const TextStyle(
                                    fontFamily: Caza.ui,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.4,
                                    color: Caza.tinta,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: GestureDetector(
                              onTap: () => Navigator.of(context).pop(),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xF2FFFFFF),
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Color(0x241C1B18),
                                        blurRadius: 10,
                                        offset: Offset(0, 3)),
                                  ],
                                ),
                                child: const Icon(Icons.close_rounded,
                                    size: 17, color: Caza.tinta),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _ChipMini(producto.categoria),
                              if (producto.marca.isNotEmpty)
                                _ChipMini(producto.marca),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _Pildora(
                                  icono: Icons.photo_camera_outlined,
                                  texto: 'Reportar precio',
                                  alTocar: () =>
                                      mostrarReportar(context, producto),
                                ),
                                const SizedBox(width: 6),
                                _Pildora(
                                  icono: Icons.chat_bubble_outline_rounded,
                                  texto: 'Enviar por WhatsApp',
                                  alTocar: () =>
                                      _enviarPorWhatsApp(context, producto),
                                ),
                                const SizedBox(width: 6),
                                _Pildora(
                                  icono: Icons.ios_share_rounded,
                                  texto: 'Compartir',
                                  alTocar: () => _compartir(context, producto),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            producto.nombre,
                            style: const TextStyle(
                              fontFamily: Caza.ui,
                              fontSize: 20,
                              height: 1.18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                              color: Caza.tinta,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            producto.desc,
                            style: const TextStyle(
                              fontFamily: Caza.ui,
                              fontSize: 12.5,
                              height: 1.55,
                              color: Caza.muted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Caza.tinta,
                              borderRadius: BorderRadius.circular(Caza.r),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        esReal
                                            ? 'PRECIO PUBLICADO'
                                            : 'MEJOR PRECIO HOY',
                                        style: const TextStyle(
                                          fontFamily: Caza.ui,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.6,
                                          color: Caza.amarillo,
                                        ),
                                      ),
                                    ),
                                    if (ahorro > 0 && !esReal)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Caza.amarillo,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          '−$ahorro%',
                                          style: const TextStyle(
                                            fontFamily: Caza.ui,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: Caza.tinta,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.end,
                                  spacing: 8,
                                  children: [
                                    Text(
                                      Formato.pesos(mejor.precio),
                                      style: const TextStyle(
                                        fontFamily: Caza.ui,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -1.4,
                                        height: 1,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      'en ${estado.tiendas[mejor.t]?.nombre ?? mejor.t}',
                                      style: const TextStyle(
                                        fontFamily: Caza.ui,
                                        fontSize: 12,
                                        color: Color(0x9EFFFFFF),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  Formato.hace(mejor.hace),
                                  style: const TextStyle(
                                    fontFamily: Caza.ui,
                                    fontSize: 11,
                                    color: Color(0x80FFFFFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          CazaBoton(
                            texto: guardado ? 'Guardado' : 'Guardar producto',
                            icono: guardado
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            tipo: guardado
                                ? TipoBoton.fantasma
                                : TipoBoton.amarillo,
                            bloque: true,
                            alTocar: () =>
                                alternarGuardadoConAcceso(context, producto),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Caza.tarjeta,
                              borderRadius: BorderRadius.circular(Caza.r),
                              border: Border.all(color: Caza.linea, width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  esReal ? 'DÓNDE VERLA' : 'OFERTAS COMPARADAS',
                                  style: const TextStyle(
                                    fontFamily: Caza.ui,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.6,
                                    color: Caza.muted,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                for (final oferta in producto.ordenadas) ...[
                                  _FilaTienda(
                                    producto: producto,
                                    oferta: oferta,
                                    esMejor: oferta == mejor,
                                    esReal: esReal,
                                    tienda: estado.tiendas[oferta.t] ??
                                        Tienda(oferta.t, 'tag'),
                                  ),
                                  const SizedBox(height: 6),
                                ],
                                if (esReal)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: Text(
                                      'Fuente: Promodescuentos. Verifica el precio en la publicación original.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: Caza.ui,
                                        fontSize: 10,
                                        letterSpacing: 0.3,
                                        color: Caza.muted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _BloqueHistorial(producto: producto),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Caza.tarjeta,
                              borderRadius: BorderRadius.circular(Caza.r),
                              border: Border.all(color: Caza.linea, width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Precio objetivo',
                                  style: TextStyle(
                                    fontFamily: Caza.ui,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4,
                                    color: Caza.tinta,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Guarda tu precio objetivo y revísalo cuando quieras.',
                                  style: TextStyle(
                                      fontFamily: Caza.ui,
                                      fontSize: 12,
                                      color: Caza.muted),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 44,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                        decoration: BoxDecoration(
                                          color: Caza.papel,
                                          borderRadius:
                                              BorderRadius.circular(Caza.rSm),
                                          border: Border.all(
                                              color: Caza.linea, width: 1.5),
                                        ),
                                        alignment: Alignment.center,
                                        child: TextField(
                                          controller: _objetivo,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                                RegExp(r'[\d.]')),
                                          ],
                                          style: const TextStyle(
                                              fontFamily: Caza.ui,
                                              fontSize: 14,
                                              color: Caza.tinta),
                                          decoration: const InputDecoration(
                                            hintText: 'Precio objetivo',
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    CazaBoton(
                                      texto: 'Avisarme',
                                      alTocar: () async {
                                        final centavos =
                                            Validadores.precioDesdeTexto(
                                                _objetivo.text);
                                        if (centavos == null) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Escribe un precio objetivo válido en pesos.'),
                                              backgroundColor: Caza.tinta,
                                            ),
                                          );
                                          return;
                                        }
                                        if (!estado.tieneSesion) {
                                          final ok = await mostrarAcceso(
                                            context,
                                            aviso:
                                                'Inicia sesión para crear una alerta de precio.',
                                          );
                                          if (!ok ||
                                              !context.mounted ||
                                              !estado.tieneSesion) {
                                            return;
                                          }
                                        }
                                        final error =
                                            await estado.crearAlertaProducto(
                                                producto, centavos);
                                        if (!context.mounted) return;
                                        if (error != null) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(error),
                                              backgroundColor: Caza.tinta,
                                            ),
                                          );
                                          return;
                                        }
                                        _objetivo.clear();
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                'Alerta guardada en ${Formato.pesos(centavos)}.'),
                                            backgroundColor: Caza.tinta,
                                          ),
                                        );
                                        final avisos = estado.avisos;
                                        if (avisos != null &&
                                            avisos.debeOfrecer) {
                                          avisos.marcarOfrecido();
                                          await pedirAvisosExplicado(
                                              context, avisos);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Se guarda en tu cuenta (Cloud Firestore) y revisamos ofertas cada 30 min.',
                                  style: TextStyle(
                                      fontFamily: Caza.ui,
                                      fontSize: 10,
                                      color: Caza.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _leyenda = TextStyle(
  fontFamily: Caza.ui,
  fontSize: 9.5,
  letterSpacing: 0.6,
  color: Caza.muted,
);

class _ChipMini extends StatelessWidget {
  const _ChipMini(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
          color: Caza.arena, borderRadius: BorderRadius.circular(4)),
      child: Text(
        texto.toUpperCase(),
        style: const TextStyle(
          fontFamily: Caza.ui,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: Caza.ciruela,
        ),
      ),
    );
  }
}

class _Pildora extends StatelessWidget {
  const _Pildora(
      {required this.icono, required this.texto, required this.alTocar});

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Caza.papel,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: alTocar,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Caza.linea, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(icono, size: 15, color: Caza.tinta),
              const SizedBox(width: 6),
              Text(
                texto,
                style: const TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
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

class _FilaTienda extends StatelessWidget {
  const _FilaTienda({
    required this.producto,
    required this.oferta,
    required this.esMejor,
    required this.esReal,
    required this.tienda,
  });

  final Producto producto;
  final Oferta oferta;
  final bool esMejor;
  final bool esReal;
  final Tienda tienda;

  @override
  Widget build(BuildContext context) {
    final envio = oferta.sinEnvio
        ? ''
        : (oferta.envio > 0
            ? ' · envío ${Formato.pesos(oferta.envio)}'
            : ' · envío gratis');
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: esMejor && !esReal ? const Color(0xFFFBF6E2) : Caza.papel,
        borderRadius: BorderRadius.circular(Caza.rSm),
        border: Border.all(
          color: esMejor && !esReal ? Caza.amarillo : Caza.linea,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Icon(iconoDe(tienda.icono), size: 18, color: Caza.ciruela),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tienda.nombre,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Caza.tinta,
                  ),
                ),
                Text(
                  '${Formato.hace(oferta.hace)}$envio',
                  style: const TextStyle(
                      fontFamily: Caza.ui, fontSize: 10, color: Caza.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formato.pesos(oferta.precio),
                style: const TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: Caza.tinta,
                ),
              ),
              if (esMejor && !esReal)
                const Text(
                  'MEJOR PRECIO',
                  style: TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: Caza.tinta,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _abrir(context, producto),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: esMejor ? Caza.tinta : Caza.tarjeta,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: esMejor ? Caza.tinta : Caza.linea, width: 1.5),
              ),
              child: Row(
                children: [
                  Text(
                    'Ir',
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: esMejor ? Colors.white : Caza.tinta,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: esMejor ? Colors.white : Caza.tinta,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Abre la publicación original. No usa canLaunchUrl: en Android 11 o
  /// posterior devuelve false sin consultas en el manifiesto y el botón no
  /// hacía nada. Solo https; si no abre, se avisa.
  Future<void> _abrir(BuildContext context, Producto producto) async {
    final url = Uri.tryParse(producto.enlace);
    var abierto = false;
    if (url != null && url.scheme == 'https' && url.host.isNotEmpty) {
      try {
        abierto = await ServiciosDeWeb.of(context).abrirEnlace(url);
      } catch (_) {
        abierto = false;
      }
    }
    if (!abierto && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No pudimos abrir el enlace. Inténtalo de nuevo.'),
            backgroundColor: Caza.tinta,
            duration: Duration(seconds: 3),
          ),
        );
    }
  }
}

class _Grafica extends CustomPainter {
  _Grafica({required this.valores});

  final List<double> valores;

  @override
  void paint(Canvas canvas, Size size) {
    if (valores.length < 2) return;
    final min = valores.reduce((a, b) => a < b ? a : b);
    final max = valores.reduce((a, b) => a > b ? a : b);
    final rango = (max - min) == 0 ? 1.0 : (max - min);
    final puntos = <Offset>[];
    for (var i = 0; i < valores.length; i++) {
      final x = size.width * (i / (valores.length - 1));
      final y =
          size.height - ((valores[i] - min) / rango) * (size.height - 12) - 6;
      puntos.add(Offset(x, y));
    }
    final relleno = Path()..moveTo(puntos.first.dx, size.height);
    for (final p in puntos) {
      relleno.lineTo(p.dx, p.dy);
    }
    relleno
      ..lineTo(puntos.last.dx, size.height)
      ..close();
    canvas.drawPath(
      relleno,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x33FFD84D), Color(0x00FFD84D)],
        ).createShader(Offset.zero & size),
    );
    final linea = Path()..moveTo(puntos.first.dx, puntos.first.dy);
    for (final p in puntos.skip(1)) {
      linea.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      linea,
      Paint()
        ..color = Caza.tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(puntos.last, 3.5, Paint()..color = Caza.amarillo);
    canvas.drawCircle(
      puntos.last,
      3.5,
      Paint()
        ..color = Caza.tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _Grafica anterior) =>
      anterior.valores != valores;
}

/// Historial tal como lo tiene la web: solo puntos registrados por el bot.
/// Sin datos no se dibuja una curva inventada.
class _BloqueHistorial extends StatelessWidget {
  const _BloqueHistorial({required this.producto});

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final serie = estado.historialReal[producto.clave] ??
        estado.historialReal[producto.id] ??
        const <double>[];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Caza.tarjeta,
        borderRadius: BorderRadius.circular(Caza.r),
        border: Border.all(color: Caza.linea, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'HISTORIAL DE PRECIO',
            style: TextStyle(
              fontFamily: Caza.ui,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
              color: Caza.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (serie.isEmpty)
            const Text(
              'Aún no hay historial para esta oferta. Se registra uno por día.',
              style: TextStyle(
                fontFamily: Caza.ui,
                fontSize: 12,
                height: 1.5,
                color: Caza.muted,
              ),
            )
          else if (serie.length == 1)
            Text(
              'Precio registrado hoy: ${Formato.pesos(serie.first.round())}. '
              'El historial se completa con los próximos días; mañana ya debería aparecer la línea.',
              style: const TextStyle(
                fontFamily: Caza.ui,
                fontSize: 12,
                height: 1.5,
                color: Caza.muted,
              ),
            )
          else ...[
            SizedBox(
              height: 110,
              width: double.infinity,
              child: CustomPaint(painter: _Grafica(valores: serie)),
            ),
            const SizedBox(height: 4),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('ANTES', style: _leyenda),
                Text('HOY', style: _leyenda),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
