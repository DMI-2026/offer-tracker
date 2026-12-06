import 'package:flutter/material.dart';

import '../../diseno/tema_app.dart';

class CargandoOfertas extends StatefulWidget {
  const CargandoOfertas({super.key});

  @override
  State<CargandoOfertas> createState() => _CargandoOfertasState();
}

class _CargandoOfertasState extends State<CargandoOfertas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _control;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).colorScheme.surface;
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final destello = oscuro ? const Color(0xFF243B4D) : ColoresApp.lima;

    return ListView.builder(
      itemCount: 3,
      itemBuilder: (_, i) => AnimatedBuilder(
        animation: _control,
        builder: (context, child) {
          final brillo = 0.5 + 0.5 * _control.value;
          final caja = Container(
            height: 112,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [
                  baseColor,
                  Color.lerp(baseColor, destello, brillo)!,
                  baseColor,
                ],
                stops: [0.0, 0.5 + 0.25 * (_control.value - 0.5), 1.0],
              ),
            ),
          );
          if (i != 0) return caja;
          return Stack(
            children: [
              caja,
              const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
            ],
          );
        },
      ),
    );
  }
}
