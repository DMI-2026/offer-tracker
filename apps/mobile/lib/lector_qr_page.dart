// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'capacidades/servicio_qr.dart';

/// O2: escáner en vivo que ejecuta una acción del caso: rellenar el producto de
/// un reporte a partir de su código de barras o QR.
class LectorQrPage extends StatelessWidget {
  const LectorQrPage({
    super.key,
    required this.servicio,
    required this.alDetectar,
  });

  final ServicioQr servicio;
  final void Function(String codigo) alDetectar;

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
