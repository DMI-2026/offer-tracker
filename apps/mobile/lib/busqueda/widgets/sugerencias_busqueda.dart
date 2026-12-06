import 'package:flutter/material.dart';

import '../../diseno/tema_app.dart';

class SugerenciasBusqueda extends StatelessWidget {
  const SugerenciasBusqueda({super.key, required this.onSeleccionar});

  final ValueChanged<String> onSeleccionar;

  static const _populares = [
    'Audífonos',
    'Smartwatch',
    'Monitor 24”',
    'Control inalámbrico',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ColoresApp.lima,
            borderRadius: BorderRadius.circular(26),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: ColoresApp.tinta,
                child: Icon(Icons.lightbulb_rounded, color: ColoresApp.lima),
              ),
              SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Busca con palabras simples',
                      style: TextStyle(
                        color: ColoresApp.tinta,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Por ejemplo: “audífonos” o “control”.',
                      style: TextStyle(color: ColoresApp.tinta, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          'Búsquedas populares',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _populares
              .map(
                (termino) => ActionChip(
                  label: Text(termino),
                  onPressed: () => onSeleccionar(termino),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
