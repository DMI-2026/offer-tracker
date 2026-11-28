import 'package:flutter/material.dart';

import '../alertas/alertas_page.dart';
import '../busqueda/repositorio_productos.dart';
import '../busqueda/servicio_cercania.dart';
import '../busqueda/servicio_conectividad.dart';
import '../busqueda/servicio_voz.dart';
import '../busqueda_page.dart';
import '../capacidades/servicios_capacidades.dart';
import '../favoritos/favoritos_page.dart';
import '../inicio/inicio_page.dart';
import '../notificaciones/servicio_notificaciones.dart';
import '../nube/cuenta_nube_page.dart';
import '../nube/repositorio_ofertas_nube.dart';
import '../reportes/repositorio_reportes.dart';
import '../reportes/reportes_controller.dart';
import '../reportes/reportes_page.dart';
import '../sesion/usuario_sesion.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repositorio,
    required this.repositorioOfertasNube,
    required this.usuario,
    required this.onCerrarSesion,
    this.conectividad,
    this.servicioVoz,
    this.cercania,
    this.brillo,
    this.onCambiarTema,
    this.notificaciones,
    this.repositorioReportes,
    this.capacidades,
  });

  final RepositorioProductos repositorio;
  final RepositorioOfertasNube repositorioOfertasNube;
  final UsuarioSesion usuario;
  final Future<void> Function() onCerrarSesion;
  final ServicioConectividad? conectividad;
  final ServicioVoz? servicioVoz;
  final ServicioCercania? cercania;
  final Brightness? brillo;
  final Future<void> Function(Brightness)? onCambiarTema;
  final ServicioNotificaciones? notificaciones;
  final RepositorioReportes? repositorioReportes;
  final ServiciosCapacidades? capacidades;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int indice = 0;
  ReportesController? _reportes;

  @override
  void initState() {
    super.initState();
    if (widget.repositorioReportes != null && widget.capacidades != null) {
      _reportes = ReportesController(
        repositorio: widget.repositorioReportes!,
        fotos: widget.capacidades!.fotosNube,
        uid: widget.usuario.id,
      );
    }
  }

  @override
  void dispose() {
    _reportes?.dispose();
    super.dispose();
  }

  void irA(int nuevoIndice) => setState(() => indice = nuevoIndice);

  @override
  Widget build(BuildContext context) {
    final paginas = <Widget>[
      InicioPage(irABuscar: () => irA(1)),
      BusquedaPage(
        repositorio: widget.repositorio,
        conectividad: widget.conectividad,
        servicioVoz: widget.servicioVoz,
        cercania: widget.cercania,
      ),
      FavoritosPage(irABuscar: () => irA(1)),
      AlertasPage(uid: widget.usuario.id),
      CuentaNubePage(
        usuario: widget.usuario,
        repositorio: widget.repositorioOfertasNube,
        onCerrarSesion: widget.onCerrarSesion,
        brillo: widget.brillo,
        onCambiarTema: widget.onCambiarTema,
        notificaciones: widget.notificaciones,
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
        ),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: const Offset(.025, 0), end: Offset.zero)
                .animate(animation),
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
    );
  }
}
