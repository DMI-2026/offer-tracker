import 'package:flutter/material.dart';

import '../../diseno/tema_app.dart';

/// Confirmación breve que se cierra sola tras guardar un reporte.
class ConfirmacionAnimada extends StatefulWidget {
  const ConfirmacionAnimada({super.key, required this.mensaje});

  final String mensaje;

  @override
  State<ConfirmacionAnimada> createState() => _ConfirmacionAnimadaState();
}

class _ConfirmacionAnimadaState extends State<ConfirmacionAnimada>
    with SingleTickerProviderStateMixin {
  late final AnimationController _control;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    Future<void>.delayed(const Duration(milliseconds: 1300), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: CurvedAnimation(
                parent: _control,
                curve: Curves.elasticOut,
              ),
              child: Container(
                width: 78,
                height: 78,
                decoration: const BoxDecoration(
                  color: ColoresApp.lima,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 44,
                  color: ColoresApp.verdeOscuro,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.mensaje,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}
