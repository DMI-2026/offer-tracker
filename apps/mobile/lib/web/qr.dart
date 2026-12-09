// Lector de códigos (O2): mismo botón que la web, dentro del buscador.

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'identidad.dart';

Future<String?> escanearCodigo(BuildContext context) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const _LectorCodigo(),
    ),
  );
}

class _LectorCodigo extends StatefulWidget {
  const _LectorCodigo();

  @override
  State<_LectorCodigo> createState() => _LectorCodigoState();
}

class _LectorCodigoState extends State<_LectorCodigo> {
  final _controlador = MobileScannerController();
  bool _leido = false;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _alDetectar(BarcodeCapture captura) {
    if (_leido) return;
    final codigo = captura.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstWhere((v) => v.isNotEmpty, orElse: () => '');
    if (codigo.isEmpty) return;
    _leido = true;
    Navigator.of(context).pop(codigo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171F26),
      body: SafeArea(
        child: Stack(
          children: [
            MobileScanner(controller: _controlador, onDetect: _alDetectar),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 28,
              child: Text(
                'Enfoca el código de barras del producto.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
