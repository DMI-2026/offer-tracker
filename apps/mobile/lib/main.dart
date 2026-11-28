import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'busqueda/repositorio_productos.dart';
import 'busqueda/repositorio_productos_con_cache.dart';
import 'busqueda/servicio_conectividad.dart';
import 'capacidades/servicios_capacidades.dart';
import 'diseno/tema_app.dart';
import 'firebase_options.dart';
import 'notificaciones/servicio_notificaciones.dart';
import 'nube/firestore_ofertas_repository.dart';
import 'nube/repositorio_ofertas_nube.dart';
import 'reportes/repositorio_reportes.dart';
import 'sesion/auth_repository.dart';
import 'sesion/firebase_auth_repository.dart';
import 'sesion/puerta_sesion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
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
    repositorio: RepositorioProductosConCache(RepositorioProductosHttp(base)),
    conectividad: ServicioConectividadDispositivo(),
    authRepository: FirebaseAuthRepository(),
    repositorioOfertasNube: FirestoreOfertasRepository(),
    repositorioReportes: FirestoreReportesRepository(),
    capacidades: ServiciosCapacidades(),
    notificaciones: notificaciones,
  ));
}

class CazaofertasApp extends StatelessWidget {
  const CazaofertasApp({
    super.key,
    required this.repositorio,
    required this.authRepository,
    required this.repositorioOfertasNube,
    this.repositorioReportes,
    this.capacidades,
    this.conectividad,
    this.notificaciones,
  });
  final RepositorioProductos repositorio;
  final ServicioConectividad? conectividad;
  final AuthRepository authRepository;
  final RepositorioOfertasNube repositorioOfertasNube;
  final RepositorioReportes? repositorioReportes;
  final ServiciosCapacidades? capacidades;
  final ServicioNotificaciones? notificaciones;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cazaofertas',
      debugShowCheckedModeBanner: false,
      theme: crearTemaApp(),
      home: PuertaSesion(
        authRepository: authRepository,
        repositorioProductos: repositorio,
        conectividad: conectividad,
        repositorioOfertasNube: repositorioOfertasNube,
        repositorioReportes: repositorioReportes,
        capacidades: capacidades,
        notificaciones: notificaciones,
      ),
    );
  }
}
