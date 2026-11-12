import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'busqueda/repositorio_productos.dart';
import 'busqueda_page.dart';

void main() {
  const url = String.fromEnvironment('API_BASE_URL',
      defaultValue: kDebugMode ? 'http://localhost:3000' : '');
  final base = Uri.parse(url);
  if (base.host.isEmpty ||
      (base.scheme != 'https' &&
          !(kDebugMode && base.scheme == 'http' && base.host == 'localhost'))) {
    throw StateError('Configura API_BASE_URL con el origen HTTPS de Express.');
  }
  runApp(CazaofertasApp(repositorio: RepositorioProductosHttp(base)));
}

class CazaofertasApp extends StatelessWidget {
  const CazaofertasApp({super.key, required this.repositorio});
  final RepositorioProductos repositorio;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cazaofertas',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: BusquedaPage(repositorio: repositorio),
    );
  }
}
