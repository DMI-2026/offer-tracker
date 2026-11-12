import 'package:flutter/material.dart';

import '../diseno/tema_app.dart';

class AlertasPage extends StatelessWidget {
  const AlertasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: ColoresApp.tinta,
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('2 alertas activas',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          )),
                      SizedBox(height: 6),
                      Text('Te avisaremos cuando lleguen a tu precio ideal.',
                          style:
                              TextStyle(color: Colors.white70, height: 1.35)),
                    ]),
              ),
              SizedBox(width: 16),
              CircleAvatar(
                radius: 28,
                backgroundColor: ColoresApp.lima,
                child: Icon(Icons.notifications_active_rounded,
                    color: ColoresApp.tinta),
              ),
            ]),
          ),
          const SizedBox(height: 26),
          Text('Siguiendo', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          const _AlertaCard(
            titulo: 'Audífonos Bluetooth',
            actual: r'$450',
            objetivo: r'$420',
            progreso: .78,
          ),
          const SizedBox(height: 14),
          const _AlertaCard(
            titulo: 'Control inalámbrico',
            actual: r'$899',
            objetivo: r'$750',
            progreso: .55,
          ),
        ],
      ),
    );
  }
}

class _AlertaCard extends StatelessWidget {
  const _AlertaCard({
    required this.titulo,
    required this.actual,
    required this.objetivo,
    required this.progreso,
  });
  final String titulo;
  final String actual;
  final String objetivo;
  final double progreso;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(titulo,
                  style: const TextStyle(
                    color: ColoresApp.tinta,
                    fontWeight: FontWeight.w800,
                  )),
            ),
            const Icon(Icons.more_horiz_rounded, color: ColoresApp.gris),
          ]),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 8,
              backgroundColor: const Color(0xFFE9EEE9),
              color: ColoresApp.verde,
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Text('Actual $actual',
                style: const TextStyle(
                  color: ColoresApp.tinta,
                  fontWeight: FontWeight.w800,
                )),
            const Spacer(),
            Text('Objetivo $objetivo',
                style: const TextStyle(color: ColoresApp.gris, fontSize: 12)),
          ]),
        ]),
      ),
    );
  }
}
