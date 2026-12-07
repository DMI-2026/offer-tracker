import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import 'servicio_qr.dart';

/// O2: escáner en vivo que ejecuta una acción del caso: anotar el código de
/// barras o QR del producto en la descripción de un reporte. La cámara se pide
/// antes, con el diálogo explicado de Reportes; si aun así falla, se explica
/// en español y se ofrece abrir Ajustes.
class LectorQrPage extends StatelessWidget {
  const LectorQrPage({
    super.key,
    required this.servicio,
    required this.alDetectar,
    this.abrirAjustes,
  });

  final ServicioQr servicio;
  final void Function(String codigo) alDetectar;

  /// Por defecto, los ajustes de la app (permission_handler).
  final Future<void> Function()? abrirAjustes;

  Future<void> _abrirAjustes() async {
    final abrir = abrirAjustes;
    if (abrir != null) {
      await abrir();
    } else {
      await openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear código')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Apunta la cámara al código de barras del producto. El lector se cierra solo cuando encuentra un código válido.',
            ),
          ),
          Expanded(
            child: MobileScanner(
              errorBuilder: (context, error) => _ErrorCamara(
                codigo: error.errorCode,
                abrirAjustes: _abrirAjustes,
              ),
              onDetect: (capture) {
                for (final barcode in capture.barcodes) {
                  final valor = servicio.normalizar(barcode.displayValue);
                  if (valor == null || !servicio.esCodigoValido(valor)) {
                    continue;
                  }
                  // El llamador decide cómo cerrar la pantalla; aquí solo se
                  // entrega el código para no hacer doble `pop`.
                  alDetectar(valor);
                  return;
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCamara extends StatelessWidget {
  const _ErrorCamara({required this.codigo, required this.abrirAjustes});

  final MobileScannerErrorCode codigo;
  final Future<void> Function() abrirAjustes;

  @override
  Widget build(BuildContext context) {
    final (mensaje, ofrecerAjustes) = switch (codigo) {
      MobileScannerErrorCode.permissionDenied => (
          'No tenemos permiso para usar la cámara. Actívalo en Ajustes o '
              'escribe el producto a mano.',
          true,
        ),
      MobileScannerErrorCode.unsupported => (
          'Este teléfono no tiene una cámara compatible con el escáner. '
              'Puedes escribir el producto a mano.',
          false,
        ),
      _ => (
          'No pudimos abrir la cámara. Revisa el permiso en Ajustes o '
              'escribe el producto a mano.',
          true,
        ),
    };
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_outlined, size: 40),
              const SizedBox(height: 12),
              Text(mensaje, textAlign: TextAlign.center),
              if (ofrecerAjustes) ...[
                const SizedBox(height: 12),
                FilledButton.tonal(
                  key: const Key('lector-abrir-ajustes'),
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
