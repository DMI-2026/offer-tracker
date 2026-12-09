import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../capacidades/servicio_foto.dart';
import '../../core/formato.dart';
import '../../core/validacion.dart';
import '../reporte.dart';

/// Lo que la persona cambió al editar; la página lo valida.
///
/// [foto] es una foto nueva (sube o reemplaza la de la nube), [quitarFoto]
/// borra la foto del reporte y [subirFotoLocal] sube la copia que un reporte
/// anterior a D-17 guarda solo en el teléfono.
typedef EdicionReporte = ({
  String tienda,
  String precio,
  FotoCapturada? foto,
  bool quitarFoto,
  bool subirFotoLocal,
});

/// Diálogo para editar tienda, precio y foto de un reporte.
///
/// Es dueño de sus controladores: se liberan cuando el diálogo sale del árbol,
/// no al volver de `showDialog`, porque durante la animación de cierre los
/// campos todavía los usan.
class DialogoEditarReporte extends StatefulWidget {
  const DialogoEditarReporte({
    super.key,
    required this.reporte,
    this.tieneFoto = false,
    this.fotoSoloLocal = false,
    this.alTomarFoto,
    this.alElegirFoto,
  });

  final Reporte reporte;

  /// El reporte ya tiene foto (en la nube o, si es antiguo, en el teléfono).
  final bool tieneFoto;

  /// La foto de un reporte antiguo está solo en este teléfono.
  final bool fotoSoloLocal;

  /// Abren la cámara o la galería; null oculta el botón.
  final Future<FotoCapturada?> Function()? alTomarFoto;
  final Future<FotoCapturada?> Function()? alElegirFoto;

  static Future<EdicionReporte?> mostrar(
    BuildContext context,
    Reporte reporte, {
    bool tieneFoto = false,
    bool fotoSoloLocal = false,
    Future<FotoCapturada?> Function()? alTomarFoto,
    Future<FotoCapturada?> Function()? alElegirFoto,
  }) =>
      showDialog<EdicionReporte>(
        context: context,
        builder: (_) => DialogoEditarReporte(
          reporte: reporte,
          tieneFoto: tieneFoto,
          fotoSoloLocal: fotoSoloLocal,
          alTomarFoto: alTomarFoto,
          alElegirFoto: alElegirFoto,
        ),
      );

  @override
  State<DialogoEditarReporte> createState() => _DialogoEditarReporteState();
}

class _DialogoEditarReporteState extends State<DialogoEditarReporte> {
  late final _tienda = TextEditingController(text: widget.reporte.tienda);
  late final _precio = TextEditingController(
    text: FormatoPrecio.textoEditable(widget.reporte.precioCentavos),
  );
  FotoCapturada? _nueva;
  bool _quitar = false;
  bool _subirLocal = false;

  @override
  void dispose() {
    _tienda.dispose();
    _precio.dispose();
    super.dispose();
  }

  Future<void> _capturar(Future<FotoCapturada?> Function() abrir) async {
    final foto = await abrir();
    if (foto == null || !mounted) return;
    setState(() {
      _nueva = foto;
      _quitar = false;
      _subirLocal = false;
    });
  }

  String get _estadoFoto {
    if (_nueva != null) return 'Foto nueva lista: se sube al guardar.';
    if (_quitar) return 'La foto se quitará al guardar.';
    if (_subirLocal) return 'La foto del teléfono se subirá al guardar.';
    if (widget.fotoSoloLocal) {
      return 'La foto está solo en este teléfono.';
    }
    return widget.tieneFoto
        ? 'Este reporte tiene foto en tu cuenta.'
        : 'Este reporte no tiene foto.';
  }

  @override
  Widget build(BuildContext context) {
    final hayFoto = (widget.tieneFoto && !_quitar) || _nueva != null;
    return AlertDialog(
      title: const Text('Editar reporte'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('editar-tienda'),
              controller: _tienda,
              maxLength: LimitesApp.tiendaMax,
              inputFormatters: [
                LengthLimitingTextInputFormatter(LimitesApp.tiendaMax),
              ],
              decoration: const InputDecoration(
                labelText: 'Tienda',
                counterText: '',
              ),
            ),
            TextField(
              key: const Key('editar-precio'),
              controller: _precio,
              keyboardType: EntradaPrecio.teclado,
              inputFormatters: EntradaPrecio.formateadores,
              decoration: const InputDecoration(
                labelText: EntradaPrecio.etiqueta,
                hintText: EntradaPrecio.ejemplo,
              ),
            ),
            const SizedBox(height: 12),
            Text(_estadoFoto, key: const Key('editar-estado-foto')),
            Wrap(
              spacing: 8,
              children: [
                if (widget.alTomarFoto case final tomar?)
                  TextButton(
                    key: const Key('editar-foto-camara'),
                    onPressed: () => _capturar(tomar),
                    child: const Text('Tomar foto'),
                  ),
                if (widget.alElegirFoto case final elegir?)
                  TextButton(
                    key: const Key('editar-foto-galeria'),
                    onPressed: () => _capturar(elegir),
                    child: const Text('Elegir de galería'),
                  ),
                if (widget.fotoSoloLocal && !_subirLocal && _nueva == null)
                  TextButton(
                    key: const Key('editar-foto-subir-local'),
                    onPressed: () => setState(() {
                      _subirLocal = true;
                      _quitar = false;
                    }),
                    child: const Text('Subir la foto del teléfono'),
                  ),
                if (hayFoto)
                  TextButton(
                    key: const Key('editar-foto-quitar'),
                    onPressed: () => setState(() {
                      _nueva = null;
                      _quitar = widget.tieneFoto;
                      _subirLocal = false;
                    }),
                    child: const Text('Quitar foto'),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop<EdicionReporte>(context, (
            tienda: _tienda.text,
            precio: _precio.text,
            foto: _nueva,
            quitarFoto: _quitar,
            subirFotoLocal: _subirLocal,
          )),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
