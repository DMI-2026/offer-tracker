import 'package:flutter/material.dart';

/// #39: sin correo verificado las reglas rechazan crear o editar reportes y
/// alertas; este aviso lo explica y ofrece comprobar o reenviar el enlace.
class AvisoVerificarCorreo extends StatelessWidget {
  const AvisoVerificarCorreo({
    super.key,
    required this.correo,
    required this.verificando,
    this.objeto = 'reportes',
    this.onComprobar,
    this.onReenviar,
  });

  final String correo;
  final bool verificando;

  /// Lo que no se puede crear sin verificar («reportes» o «alertas»).
  final String objeto;
  final VoidCallback? onComprobar;
  final VoidCallback? onReenviar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      key: const Key('aviso-verificar-correo'),
      color: tema.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Verifica tu correo para guardar',
              style: tema.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Te enviamos un enlace a $correo. Mientras no lo abras no puedes '
              'crear ni editar $objeto: así evitamos cuentas '
              'falsas. Puedes seguir consultando y borrando lo que ya '
              'guardaste.',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonal(
                  key: const Key('verificacion-comprobar'),
                  onPressed: verificando ? null : onComprobar,
                  child: const Text('Ya lo verifiqué'),
                ),
                TextButton(
                  key: const Key('verificacion-reenviar'),
                  onPressed: verificando ? null : onReenviar,
                  child: const Text('Reenviar correo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
