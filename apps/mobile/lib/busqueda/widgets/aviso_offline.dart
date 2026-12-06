import 'package:flutter/material.dart';

class AvisoOffline extends StatelessWidget {
  const AvisoOffline({super.key, required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFB65C).withValues(alpha: .22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, color: esquema.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sin conexión · mostrando el último resultado guardado.',
              style: TextStyle(color: esquema.onSurface, fontSize: 12),
            ),
          ),
          TextButton(onPressed: alTocar, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
