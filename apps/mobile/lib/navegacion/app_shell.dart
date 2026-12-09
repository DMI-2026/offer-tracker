import 'dart:async';

import 'package:flutter/material.dart';

import '../alertas/alertas_page.dart';
import '../alertas/repositorio_alertas.dart';
import '../busqueda/repositorio_productos.dart';
import '../busqueda/servicio_conectividad.dart';
import '../busqueda/servicio_voz.dart';
import '../busqueda/busqueda_page.dart';
import '../capacidades/servicios_capacidades.dart';
import '../favoritos/favoritos_controller.dart';
import '../favoritos/favoritos_page.dart';
import '../favoritos/repositorio_favoritos.dart';
import '../inicio/inicio_page.dart';
import '../notificaciones/servicio_avisos_push.dart';
import '../notificaciones/servicio_notificaciones.dart';
import '../nube/cuenta_nube_page.dart';
import '../nube/repositorio_ofertas_nube.dart';
import '../reportes/borrador_reporte.dart';
import '../reportes/repositorio_reportes.dart';
import '../reportes/reportes_controller.dart';
import '../reportes/reportes_page.dart';
import '../sesion/usuario_sesion.dart';
import 'acciones_navegacion.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repositorio,
    required this.repositorioOfertasNube,
    required this.usuario,
    required this.onCerrarSesion,
    this.repositorioFavoritos,
    this.repositorioAlertas,
    this.conectividad,
    this.servicioVoz,
    this.brillo,
    this.onCambiarTema,
    this.notificaciones,
    this.repositorioReportes,
    this.capacidades,
    this.onReenviarVerificacion,
    this.onComprobarVerificacion,
    this.avisos,
  });

  final RepositorioProductos repositorio;
  final RepositorioOfertasNube repositorioOfertasNube;
  final RepositorioFavoritos? repositorioFavoritos;
  final RepositorioAlertas? repositorioAlertas;
  final UsuarioSesion usuario;
  final Future<void> Function() onCerrarSesion;
  final ServicioConectividad? conectividad;
  final ServicioVoz? servicioVoz;
  final Brightness? brillo;
  final Future<void> Function(Brightness)? onCambiarTema;
  final ServicioNotificaciones? notificaciones;
  final RepositorioReportes? repositorioReportes;
  final ServiciosCapacidades? capacidades;
  final Future<String> Function()? onReenviarVerificacion;
  final Future<String> Function()? onComprobarVerificacion;
  final ServicioAvisosPush? avisos;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int indice = 0;
  String? _consultaPendiente;
  int _versionConsulta = 0;
  late final FavoritosController _favoritos;
  ReportesController? _reportes;
  StreamSubscription<void>? _avisoAbierto;

  /// Datos de «Reportar esta oferta» para prellenar Reportes una sola vez.
  BorradorReporte? _borrador;

  static const _indiceReportes = 5;

  @override
  void initState() {
    super.initState();
    _favoritos = FavoritosController(
      repositorio: widget.repositorioFavoritos ?? RepositorioFavoritosMemoria(),
      uid: widget.usuario.id,
    )..cargar();
    if (widget.repositorioReportes != null && widget.capacidades != null) {
      _reportes = ReportesController(
        repositorio: widget.repositorioReportes!,
        fotos: widget.capacidades!.almacenFotos,
        uid: widget.usuario.id,
      );
    }
    // Tocar un aviso de precio abre la pestaña Alertas.
    final avisos = widget.avisos;
    if (avisos != null) {
      _avisoAbierto = avisos.abrirAlertas.listen((_) {
        if (mounted) irA(3);
      });
      avisos.iniciarSesion(widget.usuario.id);
    }
  }

  @override
  void dispose() {
    _avisoAbierto?.cancel();
    _favoritos.dispose();
    _reportes?.dispose();
    super.dispose();
  }

  void irA(int nuevoIndice) => setState(() {
        indice = nuevoIndice;
        _borrador = null;
      });

  void _reportarOferta(BorradorReporte borrador) {
    if (_reportes == null) return;
    setState(() {
      _borrador = borrador;
      indice = _indiceReportes;
    });
  }

  void irABuscarTermino(String termino) {
    setState(() {
      _borrador = null;
      _consultaPendiente = termino.trim();
      _versionConsulta++;
      indice = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final paginas = <Widget>[
      InicioPage(
        irABuscar: () => irA(1),
        irABuscarTermino: irABuscarTermino,
        irAAlertas: () => irA(3),
      ),
      BusquedaPage(
        repositorio: widget.repositorio,
        conectividad: widget.conectividad,
        servicioVoz: widget.servicioVoz,
        favoritos: _favoritos,
        consultaInicial: _consultaPendiente,
        versionConsulta: _versionConsulta,
      ),
      FavoritosPage(
        uid: widget.usuario.id,
        controller: _favoritos,
        irABuscar: () => irA(1),
        irABuscarTermino: irABuscarTermino,
      ),
      AlertasPage(
        uid: widget.usuario.id,
        repositorio: widget.repositorioAlertas,
        correoVerificado: widget.usuario.correoVerificado,
        correo: widget.usuario.correo,
        onReenviarVerificacion: widget.onReenviarVerificacion,
        onComprobarVerificacion: widget.onComprobarVerificacion,
        avisos: widget.avisos,
      ),
      CuentaNubePage(
        usuario: widget.usuario,
        repositorio: widget.repositorioOfertasNube,
        onCerrarSesion: widget.onCerrarSesion,
        brillo: widget.brillo,
        onCambiarTema: widget.onCambiarTema,
        notificaciones: widget.notificaciones,
        avisos: widget.avisos,
      ),
      if (_reportes != null)
        ReportesPage(
          controller: _reportes!,
          usuario: widget.usuario,
          foto: widget.capacidades!.foto,
          ubicacion: widget.capacidades!.ubicacion,
          biometria: widget.capacidades!.biometria,
          compartir: widget.capacidades!.compartir,
          contacto: widget.capacidades!.contacto,
          qr: widget.capacidades!.qr,
          borrador: _borrador,
          onReenviarVerificacion: widget.onReenviarVerificacion,
          onComprobarVerificacion: widget.onComprobarVerificacion,
        ),
    ];

    return AccionesNavegacion(
      reportarOferta: _reportes == null ? null : _reportarOferta,
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(.025, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(key: ValueKey(indice), child: paginas[indice]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: indice,
          onDestinationSelected: irA,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Inicio',
            ),
            const NavigationDestination(
              icon: Icon(Icons.search_rounded),
              selectedIcon: Icon(Icons.search_rounded),
              label: 'Buscar',
            ),
            const NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Favoritos',
            ),
            const NavigationDestination(
              icon: Icon(Icons.notifications_none_rounded),
              selectedIcon: Icon(Icons.notifications_rounded),
              label: 'Alertas',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Cuenta',
            ),
            if (_reportes != null)
              const NavigationDestination(
                icon: Icon(Icons.add_location_alt_outlined),
                selectedIcon: Icon(Icons.add_location_alt_rounded),
                label: 'Reportes',
              ),
          ],
        ),
      ),
    );
  }
}
