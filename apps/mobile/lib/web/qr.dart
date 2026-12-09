// Lector de códigos (O2): mismo botón que la web, dentro del buscador.
// Reutiliza el flujo de permiso (`pedirPermisoExplicado`) y la validación
// (`ServicioQr`) de `capacidades/`: explica la cámara antes de abrirla, maneja
// los tres estados y solo devuelve códigos válidos y normalizados.

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../capacidades/flujo_permiso.dart';
import '../capacidades/servicio_foto.dart';
import '../capacidades/servicio_qr.dart';
import 'identidad.dart';

const textoPropositoCodigo =
    'Usamos la cámara sólo para leer el código de barras del producto y '
    'anotarlo en la descripción. No tomamos ni guardamos fotos. Si la niegas, '
    'puedes escribir los datos a mano.';

const textoAlternativaCodigo =
    'Puedes escribir el nombre o el código a mano en el buscador.';

const textoCodigoInvalido =
    'Ese código no es válido. Prueba con el código de barras del producto.';

/// Abre el lector y devuelve el código normalizado, o `null` si no hubo
/// lectura (permiso no concedido, lector cerrado). [foto] da el estado y la
/// solicitud de la cámara; [qr] valida y normaliza; [abrirLector] sustituye la
/// pantalla del lector (pruebas).
Future<String?> escanearCodigo(
  BuildContext context, {
  ServicioFoto? foto,
  ServicioQr? qr,
  Future<String?> Function(
    BuildContext context,
    ServicioQr qr,
    Future<void> Function() abrirAjustes,
  )? abrirLector,
}) async {
  final camara = foto ?? ServicioFotoDispositivo();
  final servicio = qr ?? ServicioQrDispositivo();
  final ok = await pedirPermisoExplicado(
    context,
    titulo: 'Usar la cámara para escanear',
    explicacion: textoPropositoCodigo,
    consultar: camara.estadoCamara,
    solicitar: camara.solicitarCamara,
    abrirAjustes: camara.abrirAjustes,
  );
  if (!context.mounted) return null;
  if (!ok) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(textoAlternativaCodigo),
          backgroundColor: Caza.tinta,
        ),
      );
    return null;
  }
  return (abrirLector ?? _abrirLector)(context, servicio, camara.abrirAjustes);
}

Future<String?> _abrirLector(
  BuildContext context,
  ServicioQr qr,
  Future<void> Function() abrirAjustes,
) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _LectorCodigo(servicio: qr, abrirAjustes: abrirAjustes),
    ),
  );
}

class _LectorCodigo extends StatefulWidget {
  const _LectorCodigo({required this.servicio, required this.abrirAjustes});

  final ServicioQr servicio;
  final Future<void> Function() abrirAjustes;

  @override
  State<_LectorCodigo> createState() => _LectorCodigoState();
}

class _LectorCodigoState extends State<_LectorCodigo> {
  final _controlador = MobileScannerController();
  bool _leido = false;
  String? _aviso;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _alDetectar(BarcodeCapture captura) {
    if (_leido) return;
    var hayTexto = false;
    for (final barcode in captura.barcodes) {
      final valor = widget.servicio.normalizar(barcode.rawValue);
      if (valor == null) continue;
      hayTexto = true;
      if (!widget.servicio.esCodigoValido(valor)) continue;
      _leido = true;
      Navigator.of(context).pop(valor);
      return;
    }
    if (hayTexto && _aviso == null) {
      setState(() => _aviso = textoCodigoInvalido);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171F26),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _controlador,
              onDetect: _alDetectar,
              errorBuilder: (context, error) => _ErrorCamara(
                codigo: error.errorCode,
                abrirAjustes: widget.abrirAjustes,
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 28,
              child: Text(
                _aviso ?? 'Enfoca el código de barras del producto.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 13,
                  color: _aviso == null ? Colors.white : Caza.amarillo,
                  fontWeight: _aviso == null ? null : FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Si la cámara falla con el lector ya abierto (p. ej. el permiso se quitó en
/// Ajustes): mensaje en español, alternativa y, si ayuda, «Abrir ajustes».
class _ErrorCamara extends StatelessWidget {
  const _ErrorCamara({required this.codigo, required this.abrirAjustes});

  final MobileScannerErrorCode codigo;
  final Future<void> Function() abrirAjustes;

  @override
  Widget build(BuildContext context) {
    final ofrecerAjustes = codigo != MobileScannerErrorCode.unsupported;
    final mensaje = codigo == MobileScannerErrorCode.unsupported
        ? 'Este teléfono no tiene una cámara compatible con el lector.'
        : 'No pudimos usar la cámara. Revisa el permiso en Ajustes.';
    return ColoredBox(
      color: const Color(0xFF171F26),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                size: 40,
                color: Colors.white,
              ),
              const SizedBox(height: 12),
              Text(
                '$mensaje $textoAlternativaCodigo',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
              if (ofrecerAjustes) ...[
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('lector-abrir-ajustes'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Caza.amarillo,
                    foregroundColor: Caza.tinta,
                  ),
                  onPressed: abrirAjustes,
                  child: const Text('Abrir ajustes'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
