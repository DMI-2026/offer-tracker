import 'package:flutter/material.dart';

import '../alertas/repositorio_alertas.dart';
import '../busqueda/repositorio_productos.dart';
import '../busqueda/servicio_cercania.dart';
import '../busqueda/servicio_conectividad.dart';
import '../busqueda/servicio_voz.dart';
import '../capacidades/servicios_capacidades.dart';
import '../favoritos/repositorio_favoritos.dart';
import '../navegacion/app_shell.dart';
import '../notificaciones/servicio_avisos_push.dart';
import '../notificaciones/servicio_notificaciones.dart';
import '../nube/repositorio_ofertas_nube.dart';
import '../reportes/repositorio_reportes.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'login_registro_page.dart';

class PuertaSesion extends StatefulWidget {
  const PuertaSesion({
    super.key,
    required this.authRepository,
    required this.repositorioProductos,
    required this.repositorioOfertasNube,
    this.repositorioFavoritos,
    this.repositorioAlertas,
    this.conectividad,
    this.servicioVoz,
    this.cercania,
    this.brillo,
    this.onCambiarTema,
    this.notificaciones,
    this.repositorioReportes,
    this.capacidades,
    this.avisos,
  });

  final AuthRepository authRepository;
  final RepositorioProductos repositorioProductos;
  final RepositorioOfertasNube repositorioOfertasNube;
  final RepositorioFavoritos? repositorioFavoritos;
  final RepositorioAlertas? repositorioAlertas;
  final ServicioConectividad? conectividad;
  final ServicioVoz? servicioVoz;
  final ServicioCercania? cercania;
  final Brightness? brillo;
  final Future<void> Function(Brightness)? onCambiarTema;
  final ServicioNotificaciones? notificaciones;
  final RepositorioReportes? repositorioReportes;
  final ServiciosCapacidades? capacidades;
  final ServicioAvisosPush? avisos;

  @override
  State<PuertaSesion> createState() => _PuertaSesionState();
}

class _PuertaSesionState extends State<PuertaSesion> {
  late final AuthController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AuthController(widget.authRepository);
  }

  /// Borra el token del teléfono mientras la sesión aún puede borrar
  /// `dispositivos/{uid}`; luego cierra la sesión.
  Future<void> _cerrarSesion() async {
    await widget.avisos?.cerrarSesion();
    await _controller.cerrarSesion();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.inicializando) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final usuario = _controller.usuario;
        if (usuario == null) {
          return LoginRegistroPage(controller: _controller);
        }
        return AppShell(
          repositorio: widget.repositorioProductos,
          conectividad: widget.conectividad,
          servicioVoz: widget.servicioVoz,
          cercania: widget.cercania,
          brillo: widget.brillo,
          onCambiarTema: widget.onCambiarTema,
          repositorioOfertasNube: widget.repositorioOfertasNube,
          repositorioFavoritos: widget.repositorioFavoritos,
          repositorioAlertas: widget.repositorioAlertas,
          usuario: usuario,
          onCerrarSesion: _cerrarSesion,
          onReenviarVerificacion: _controller.reenviarVerificacion,
          onComprobarVerificacion: _controller.comprobarVerificacion,
          notificaciones: widget.notificaciones,
          repositorioReportes: widget.repositorioReportes,
          capacidades: widget.capacidades,
          avisos: widget.avisos,
        );
      },
    );
  }
}
