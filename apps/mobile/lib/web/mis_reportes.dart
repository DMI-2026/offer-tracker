// Mis reportes (F2): lista, edita y borra los reportes de la cuenta. Lee
// `reportes` con `uid` == sesión y la foto de `fotos/{id}` (D-17) con los
// servicios ya probados de la app (ReportesController).

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../capacidades/servicio_foto.dart';
import '../core/formato.dart';
import '../core/validacion.dart';
import '../reportes/reporte.dart';
import '../reportes/reportes_controller.dart';
import 'identidad.dart';
import 'reporte_comun.dart';
import 'servicios_reportes.dart';
import 'ui.dart';

/// Abre «Mis reportes» como pantalla completa.
Future<void> abrirMisReportes(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const MisReportesPantalla()),
  );
}

class MisReportesPantalla extends StatefulWidget {
  const MisReportesPantalla({super.key});

  @override
  State<MisReportesPantalla> createState() => _MisReportesPantallaState();
}

class _MisReportesPantallaState extends State<MisReportesPantalla> {
  ReportesController? _controller;
  late final ServiciosReportes _servicios = ServiciosReportesDe.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sesion = TiendasDe.of(context).sesion;
    if (_controller == null && sesion != null) {
      _controller = ReportesController(
        repositorio: _servicios.repositorio,
        fotos: _servicios.capacidades.almacenFotos,
        uid: sesion.id,
      )..cargar();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texto), backgroundColor: Caza.tinta),
      );
  }

  Future<void> _verFoto(Reporte reporte) async {
    final controller = _controller!;
    await showDialog<void>(
      context: context,
      builder: (_) => _DialogoFoto(
        titulo: reporte.producto,
        lectura: controller.leerFoto(reporte),
      ),
    );
  }

  Future<void> _editar(Reporte reporte) async {
    final controller = _controller!;
    if (!TiendasDe.of(context).correoVerificado) {
      _aviso('Verifica tu correo para guardar o editar reportes.');
      return;
    }
    final edicion = await showModalBottomSheet<_Edicion>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Caza.papel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EditarReporte(
        reporte: reporte,
        tieneFoto: controller.tieneFoto(reporte),
        servicios: _servicios,
      ),
    );
    if (edicion == null || !mounted) return;
    final centavos = Validadores.precioDesdeTexto(edicion.precio);
    if (centavos == null) {
      _aviso(Validadores.mensajePrecioTexto);
      return;
    }
    final autorizado = await autorizarConBiometria(
      _servicios.capacidades.biometria,
      razon: 'Confirma que quieres editar este reporte.',
      avisar: _aviso,
    );
    if (!autorizado || !mounted) return;
    final ok = await controller.actualizar(
      reporte: reporte,
      producto: reporte.producto,
      tienda: edicion.tienda,
      precioCentavos: centavos,
      descripcion: edicion.descripcion,
      zona: reporte.zona,
      foto: edicion.foto,
      quitarFoto: edicion.quitarFoto,
    );
    _aviso(
      ok
          ? 'Reporte actualizado.'
          : controller.error ?? 'No se pudo actualizar el reporte.',
    );
  }

  Future<void> _borrar(Reporte reporte) async {
    final controller = _controller!;
    final confirmo = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Caza.papel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Caza.r),
        ),
        title: const Text(
          '¿Borrar reporte?',
          style: TextStyle(
            fontFamily: Caza.ui,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Caza.tinta,
          ),
        ),
        content: Text(
          'Se borrará “${reporte.producto}” de tu cuenta, con su foto.',
          style: const TextStyle(
            fontFamily: Caza.ui,
            fontSize: 13,
            color: Caza.muted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancelar',
              style: TextStyle(fontFamily: Caza.ui, color: Caza.muted),
            ),
          ),
          CazaBoton(
            texto: 'Borrar',
            sm: true,
            alTocar: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (confirmo != true || !mounted) return;
    final autorizado = await autorizarConBiometria(
      _servicios.capacidades.biometria,
      razon: 'Confirma que quieres borrar este reporte.',
      avisar: _aviso,
    );
    if (!autorizado || !mounted) return;
    // Primero se borra fotos/{id} y luego el reporte.
    final ok = await controller.borrar(reporte, fotoPrimero: true);
    _aviso(
      ok
          ? 'Reporte borrado.'
          : controller.error ?? 'No se pudo borrar el reporte.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Caza.papel,
      appBar: AppBar(
        backgroundColor: Caza.tarjeta,
        foregroundColor: Caza.tinta,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('MIS REPORTES', style: Caza.seccion),
      ),
      body: SafeArea(
        child: controller == null
            ? const Vacio(
                icono: 'reporte',
                texto: 'Inicia sesión para ver tus reportes.',
              )
            : ListenableBuilder(
                listenable: controller,
                builder: (context, _) => _contenido(controller),
              ),
      ),
    );
  }

  Widget _contenido(ReportesController controller) {
    final reportes = controller.reportes;
    if (controller.cargando && reportes.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Caza.tinta, strokeWidth: 2),
      );
    }
    if (controller.error != null && reportes.isEmpty) {
      return ListView(
        children: [
          Vacio(
            icono: 'reporte',
            texto: controller.error!,
            accion: CazaBoton(
              texto: 'Reintentar',
              tipo: TipoBoton.fantasma,
              sm: true,
              alTocar: controller.cargar,
            ),
          ),
        ],
      );
    }
    if (reportes.isEmpty) {
      return ListView(
        children: const [
          Vacio(
            icono: 'reporte',
            texto:
                'Aún no reportas precios. Se hace desde la ficha de un producto.',
          ),
        ],
      );
    }
    return ListView(
      children: [
        SeccionCab(titulo: 'TUS REPORTES', dato: '${reportes.length}'),
        for (final reporte in reportes)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: _TarjetaReporte(
              key: Key('reporte-${reporte.id}'),
              reporte: reporte,
              tieneFoto: controller.tieneFoto(reporte),
              alVerFoto: () => _verFoto(reporte),
              alEditar: () => _editar(reporte),
              alBorrar: () => _borrar(reporte),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _TarjetaReporte extends StatelessWidget {
  const _TarjetaReporte({
    super.key,
    required this.reporte,
    required this.tieneFoto,
    required this.alVerFoto,
    required this.alEditar,
    required this.alBorrar,
  });

  final Reporte reporte;
  final bool tieneFoto;
  final VoidCallback alVerFoto;
  final VoidCallback alEditar;
  final VoidCallback alBorrar;

  @override
  Widget build(BuildContext context) {
    return FilaLista(
      hijo: Padding(
        padding: const EdgeInsets.all(3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    reporte.producto,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Caza.filaTitulo,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${FormatoPrecio.pesos(reporte.precioCentavos)} MXN',
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: Caza.tinta,
                  ),
                ),
              ],
            ),
            Text('${reporte.tienda} · ${reporte.zona}', style: Caza.filaSub),
            if (reporte.descripcion.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(reporte.descripcion, style: Caza.filaSub),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (tieneFoto)
                  CazaBoton(
                    texto: 'Ver foto',
                    tipo: TipoBoton.fantasma,
                    sm: true,
                    alTocar: alVerFoto,
                  ),
                CazaBoton(
                  texto: 'Editar',
                  tipo: TipoBoton.fantasma,
                  sm: true,
                  alTocar: alEditar,
                ),
                CazaBoton(
                  texto: 'Borrar',
                  tipo: TipoBoton.fantasma,
                  sm: true,
                  alTocar: alBorrar,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogoFoto extends StatelessWidget {
  const _DialogoFoto({required this.titulo, required this.lectura});

  final String titulo;
  final Future<Uint8List?> lectura;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Caza.papel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Caza.r),
      ),
      title: Text(titulo, style: Caza.filaTitulo),
      content: SizedBox(
        width: 320,
        child: FutureBuilder<Uint8List?>(
          future: lectura,
          builder: (context, estado) {
            if (estado.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 200,
                child: Center(
                  child: CircularProgressIndicator(
                    color: Caza.tinta,
                    strokeWidth: 2,
                  ),
                ),
              );
            }
            final bytes = estado.data;
            if (bytes == null) {
              return const Text(
                'No se pudo cargar la foto.',
                style: TextStyle(fontFamily: Caza.ui, color: Caza.muted),
              );
            }
            return ClipRRect(
              borderRadius: BorderRadius.circular(Caza.rSm),
              child: Image.memory(
                bytes,
                key: const Key('foto-reporte'),
                fit: BoxFit.contain,
                semanticLabel: 'Foto del reporte',
                errorBuilder: (context, error, stack) => const Text(
                  'No se pudo mostrar la foto.',
                  style: TextStyle(fontFamily: Caza.ui, color: Caza.muted),
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cerrar',
            style: TextStyle(fontFamily: Caza.ui, color: Caza.tinta),
          ),
        ),
      ],
    );
  }
}

typedef _Edicion = ({
  String tienda,
  String precio,
  String descripcion,
  FotoCapturada? foto,
  bool quitarFoto,
});

class _EditarReporte extends StatefulWidget {
  const _EditarReporte({
    required this.reporte,
    required this.tieneFoto,
    required this.servicios,
  });

  final Reporte reporte;
  final bool tieneFoto;
  final ServiciosReportes servicios;

  @override
  State<_EditarReporte> createState() => _EditarReporteState();
}

class _EditarReporteState extends State<_EditarReporte> {
  late final _tienda = TextEditingController(text: widget.reporte.tienda);
  late final _precio = TextEditingController(
    text: FormatoPrecio.textoEditable(widget.reporte.precioCentavos),
  );
  late final _descripcion = TextEditingController(
    text: widget.reporte.descripcion,
  );
  FotoCapturada? _nueva;
  bool _quitar = false;
  String _error = '';

  @override
  void dispose() {
    _tienda.dispose();
    _precio.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _capturar({required bool camara}) async {
    setState(() => _error = '');
    final foto = await capturarFotoReporte(
      context,
      widget.servicios.capacidades.foto,
      camara: camara,
      avisar: (mensaje) {
        if (mounted) setState(() => _error = mensaje);
      },
    );
    if (foto == null || !mounted) return;
    setState(() {
      _nueva = foto;
      _quitar = false;
    });
  }

  String get _estadoFoto {
    if (_nueva != null) return 'Foto nueva lista: se sube al guardar.';
    if (_quitar) return 'La foto se quitará al guardar.';
    return widget.tieneFoto
        ? 'Este reporte tiene foto en tu cuenta.'
        : 'Este reporte no tiene foto.';
  }

  void _guardar() {
    final tiendaError = Validadores.tienda(_tienda.text);
    if (tiendaError != null) {
      setState(() => _error = tiendaError);
      return;
    }
    Navigator.of(context).pop<_Edicion>((
      tienda: _tienda.text,
      precio: _precio.text,
      descripcion: _descripcion.text,
      foto: _nueva,
      quitarFoto: _quitar,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final hayFoto = (widget.tieneFoto && !_quitar) || _nueva != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Editar reporte',
                      style: TextStyle(
                        fontFamily: Caza.display,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: Caza.tinta,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    iconSize: 18,
                    icon: const Icon(Icons.close_rounded),
                    color: Caza.tinta,
                  ),
                ],
              ),
              Text(widget.reporte.producto, style: Caza.filaTitulo),
              const SizedBox(height: 14),
              const Text('PRECIO Y TIENDA', style: estiloEtiquetaReporte),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: CampoReporte(
                      controlador: _precio,
                      pista: 'Precio en pesos',
                      numerico: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CampoReporte(controlador: _tienda, pista: 'Tienda'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('DESCRIPCIÓN', style: estiloEtiquetaReporte),
              const SizedBox(height: 6),
              CampoReporte(
                controlador: _descripcion,
                pista: 'Ej. Estaba en oferta en la caja',
                lineas: 2,
              ),
              const SizedBox(height: 14),
              const Text('FOTO', style: estiloEtiquetaReporte),
              const SizedBox(height: 6),
              Text(_estadoFoto, style: Caza.filaSub),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  CazaBoton(
                    texto: 'Tomar foto',
                    tipo: TipoBoton.fantasma,
                    sm: true,
                    alTocar: () => _capturar(camara: true),
                  ),
                  CazaBoton(
                    texto: 'Galería',
                    tipo: TipoBoton.fantasma,
                    sm: true,
                    alTocar: () => _capturar(camara: false),
                  ),
                  if (hayFoto)
                    CazaBoton(
                      texto: 'Quitar foto',
                      tipo: TipoBoton.fantasma,
                      sm: true,
                      alTocar: () => setState(() {
                        _nueva = null;
                        _quitar = widget.tieneFoto;
                      }),
                    ),
                ],
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  _error,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 12,
                    color: Caza.rosaTexto,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              CazaBoton(
                texto: 'Guardar cambios',
                bloque: true,
                alTocar: _guardar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
