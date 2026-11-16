import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'busqueda/repositorio_productos.dart';
import 'busqueda_page.dart';
import 'firebase_options.dart';
import 'notificaciones/servicio_notificaciones.dart';
import 'repositories/auth_repository.dart';
import 'repositories/firebase_auth_repository.dart';
import 'repositories/firestore_producto_repository.dart';
import 'repositories/producto_repository.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/productos_view_model.dart';
import 'views/catalogo_view.dart';
import 'views/puerta_sesion_view.dart';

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
    repositorio: RepositorioProductosHttp(base),
    notificaciones: notificaciones,
    authRepository: FirebaseAuthRepository(),
    productoRepository: FirestoreProductoRepository(),
  ));
}

class CazaofertasApp extends StatelessWidget {
  const CazaofertasApp({
    super.key,
    required this.repositorio,
    this.notificaciones,
    this.authRepository,
    this.productoRepository,
  });

  final RepositorioProductos repositorio;
  final ServicioNotificaciones? notificaciones;
  final AuthRepository? authRepository;
  final ProductoRepository? productoRepository;

  @override
  Widget build(BuildContext context) {
    final busqueda = BusquedaPage(
      repositorio: repositorio,
      notificaciones: notificaciones,
    );

    return MaterialApp(
      title: 'Cazaofertas',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: authRepository != null
          ? PuertaSesionView(
              viewModel: AuthViewModel(repository: authRepository!),
              homeBuilder: (context, usuario, onCerrarSesion) {
                return CatalogoView(
                  viewModel: ProductosViewModel(
                    repository:
                        productoRepository ?? FirestoreProductoRepository(),
                  ),
                  onCerrarSesion: onCerrarSesion,
                  busquedaWidget: busqueda,
                );
              },
            )
          : busqueda,
    );
  }
}
