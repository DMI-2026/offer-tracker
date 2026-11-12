import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'busqueda/repositorio_productos.dart';
import 'diseno/tema_app.dart';
import 'navegacion/app_shell.dart';
import 'notificaciones/servicio_notificaciones.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('API_BASE_URL',
      defaultValue: kDebugMode ? 'http://localhost:3000' : '');
  final base = Uri.parse(url);
  if (base.host.isEmpty ||
      (base.scheme != 'https' &&
          !(kDebugMode && base.scheme == 'http' && base.host == 'localhost'))) {
    throw StateError('Configura API_BASE_URL con el origen HTTPS de Express.');
  }
  final notificaciones = ServicioNotificacionesLocal();
  await notificaciones.inicializar();
  runApp(CazaofertasApp(
    repositorio: RepositorioProductosHttp(base),
    notificaciones: notificaciones,
  ));
}

class CazaofertasApp extends StatelessWidget {
  const CazaofertasApp({
    super.key,
    required this.repositorio,
    this.notificaciones,
  });
  final RepositorioProductos repositorio;
  final ServicioNotificaciones? notificaciones;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cazaofertas',
      debugShowCheckedModeBanner: false,
      theme: crearTemaApp(),
      home: AppShell(
        repositorio: repositorio,
        notificaciones: notificaciones,
      ),
    );
  }
}
