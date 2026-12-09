import 'package:flutter/material.dart';

import '../diseno/tema_app.dart';
import 'preferencias_onboarding.dart';

/// Onboarding de tres pantallas: qué hace la app, cómo reportar y privacidad.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.preferencias,
    required this.alTerminar,
  });

  final PreferenciasOnboarding preferencias;
  final VoidCallback alTerminar;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _control = PageController();
  int _pagina = 0;

  static const _pasos = [
    (
      icono: Icons.search_rounded,
      titulo: 'Compara en segundos',
      texto:
          'Busca un producto y ordenamos las ofertas de menor a mayor precio para que decidas sin perder tiempo.',
    ),
    (
      icono: Icons.add_location_alt_rounded,
      titulo: 'Guarda los precios que ves',
      texto:
          'Anota el precio y la tienda, y agrega una foto si quieres. Tus reportes son privados: solo tú los ves. Puedes escanear el código del producto.',
    ),
    (
      icono: Icons.privacy_tip_rounded,
      titulo: 'Tus datos, bajo tu control',
      texto:
          'Solicitamos permisos solo cuando los necesitas. Tu foto se sube a tu cuenta, solo tú la ves, y tu ubicación se asocia únicamente a tu reporte.',
    ),
  ];

  Future<void> _terminar() async {
    await widget.preferencias.marcarVisto();
    if (mounted) widget.alTerminar();
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColoresApp.crema,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const Key('onboarding-omitir'),
                onPressed: _terminar,
                child: const Text('Omitir'),
              ),
            ),
            Expanded(
              child: PageView.builder(
                key: const Key('onboarding-paginas'),
                controller: _control,
                itemCount: _pasos.length,
                onPageChanged: (indice) => setState(() => _pagina = indice),
                itemBuilder: (_, indice) {
                  final paso = _pasos[indice];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 132,
                          height: 132,
                          decoration: const BoxDecoration(
                            color: ColoresApp.lima,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            paso.icono,
                            size: 64,
                            color: ColoresApp.verdeOscuro,
                          ),
                        ),
                        const SizedBox(height: 34),
                        Text(
                          paso.titulo,
                          key: Key('onboarding-titulo-$indice'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          paso.texto,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pasos.length,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _pagina ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _pagina
                        ? ColoresApp.verdeOscuro
                        : ColoresApp.gris.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
              child: FilledButton(
                key: const Key('onboarding-siguiente'),
                onPressed: () {
                  if (_pagina < _pasos.length - 1) {
                    _control.nextPage(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                    );
                  } else {
                    _terminar();
                  }
                },
                child: Text(
                  _pagina < _pasos.length - 1 ? 'Siguiente' : 'Empezar',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
