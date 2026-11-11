import 'package:flutter/material.dart';

import 'busqueda_page.dart';

void main() {
  runApp(const CazaofertasApp());
}

class CazaofertasApp extends StatelessWidget {
  const CazaofertasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cazaofertas',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const BusquedaPage(),
    );
  }
}
