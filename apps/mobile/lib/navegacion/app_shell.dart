import 'package:flutter/material.dart';

import '../alertas/alertas_page.dart';
import '../busqueda/repositorio_productos.dart';
import '../busqueda_page.dart';
import '../favoritos/favoritos_page.dart';
import '../inicio/inicio_page.dart';
import '../notificaciones/servicio_notificaciones.dart';
import '../nube/cuenta_nube_page.dart';
import '../nube/repositorio_ofertas_nube.dart';
import '../sesion/usuario_sesion.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repositorio,
    required this.repositorioOfertasNube,
    required this.usuario,
    required this.onCerrarSesion,
    this.notificaciones,
  });

  final RepositorioProductos repositorio;
  final RepositorioOfertasNube repositorioOfertasNube;
  final UsuarioSesion usuario;
  final Future<void> Function() onCerrarSesion;
  final ServicioNotificaciones? notificaciones;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int indice = 0;

  void irA(int nuevoIndice) => setState(() => indice = nuevoIndice);

  @override
  Widget build(BuildContext context) {
    final paginas = [
      InicioPage(irABuscar: () => irA(1)),
      BusquedaPage(repositorio: widget.repositorio),
      FavoritosPage(irABuscar: () => irA(1)),
      const AlertasPage(),
      CuentaNubePage(
        usuario: widget.usuario,
        repositorio: widget.repositorioOfertasNube,
        onCerrarSesion: widget.onCerrarSesion,
        notificaciones: widget.notificaciones,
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
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            label: 'Buscar',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border_rounded),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Favoritos',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none_rounded),
            selectedIcon: Icon(Icons.notifications_rounded),
            label: 'Alertas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Cuenta',
          ),
        ],
      ),
    );
  }
}
