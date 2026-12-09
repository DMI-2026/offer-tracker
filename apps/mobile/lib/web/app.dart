// Interfaz principal de Cazaofertas (diseño amarillo idéntico a apps/web),
// conectada a Firebase Auth, Cloud Firestore (favoritos y alertas) y FCM.

import 'dart:async';

import '../version_app.dart';

import 'package:firebase_core/firebase_core.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../alertas/repositorio_alertas.dart';
import '../core/validacion.dart';
import '../diseno/dialogo_confirmacion.dart';
import '../capacidades/servicios_capacidades.dart';
import '../favoritos/repositorio_favoritos.dart';
import '../notificaciones/dialogo_avisos.dart';
import '../notificaciones/servicio_avisos_push.dart';
import '../reportes/repositorio_reportes.dart';
import '../sesion/auth_repository.dart';
import '../sesion/firebase_auth_repository.dart';
import 'acceso.dart';
import 'ajustes.dart';
import 'qr.dart';
import 'datos.dart';
import 'ficha.dart';
import 'identidad.dart';
import 'servicios.dart';
import 'servicios_reportes.dart';
import 'sesion.dart';
import 'ui.dart';

/// Alterna el estado de guardado pidiendo sesión si hace falta (P-04, H-04).
Future<void> alternarGuardadoConAcceso(
  BuildContext context,
  Producto producto,
) async {
  final estado = TiendasDe.of(context);
  if (!estado.tieneSesion) {
    final autenticado = await mostrarAcceso(
      context,
      aviso: 'Inicia sesión para guardar productos en tu cuenta.',
    );
    if (!autenticado || !context.mounted || !estado.tieneSesion) return;
  }
  final resultado = await estado.alternarFavorito(producto);
  if (!context.mounted) return;
  if (resultado.error != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(resultado.error!), backgroundColor: Caza.tinta),
    );
  }
}

class CazaApp extends StatefulWidget {
  const CazaApp({
    super.key,
    this.authRepository,
    this.repositorioFavoritos,
    this.repositorioAlertas,
    this.avisos,
    this.servicios,
    this.descargarOfertas,
    this.repositorioReportes,
    this.capacidades,
  });

  final AuthRepository? authRepository;
  final RepositorioFavoritos? repositorioFavoritos;
  final RepositorioAlertas? repositorioAlertas;
  final ServicioAvisosPush? avisos;

  /// Servicios del dispositivo (compartir, WhatsApp, recordatorio, voz); sin
  /// ellos se usan los reales. Las pruebas pasan dobles.
  final ServiciosWeb? servicios;

  /// Cómo se bajan las ofertas publicadas (https); por defecto `http`. Las
  /// pruebas pasan un doble para no salir a la red.
  final Future<String?> Function(Uri url)? descargarOfertas;

  /// Reportes de precio y capacidades del dispositivo (foto, ubicación,
  /// biometría); por defecto los reales. Las pruebas los sustituyen.
  final RepositorioReportes? repositorioReportes;
  final ServiciosCapacidades? capacidades;

  @override
  State<CazaApp> createState() => _CazaAppState();
}

class _CazaAppState extends State<CazaApp> {
  late final Future<CazaEstado> _estadoFuture;
  late final ServiciosWeb _servicios = ServiciosWeb();
  late final ServiciosReportes _serviciosReportes = ServiciosReportes(
    capacidades: widget.capacidades,
    repositorio: widget.repositorioReportes,
  );
  CazaEstado? _instancia;

  @override
  void initState() {
    super.initState();
    final hayFirebase = Firebase.apps.isNotEmpty;
    _estadoFuture = CazaEstado.cargar(
      authRepository: widget.authRepository ??
          (hayFirebase ? FirebaseAuthRepository() : AuthRepositorioMemoria()),
      repositorioFavoritos: widget.repositorioFavoritos ??
          (hayFirebase
              ? FirestoreFavoritosRepository()
              : RepositorioFavoritosMemoria()),
      descargar: widget.descargarOfertas,
      repositorioAlertas: widget.repositorioAlertas ??
          (hayFirebase
              ? FirestoreAlertasRepository()
              : RepositorioAlertasMemoria()),
      avisos: widget.avisos,
    ).then((cargado) {
      _instancia = cargado;
      return cargado;
    });
  }

  @override
  void dispose() {
    _instancia?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CazaEstado>(
      future: _estadoFuture,
      builder: (context, snap) {
        if (snap.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: temaCazaofertas(),
            home: Scaffold(
              body: Center(
                child: Text('No se pudo iniciar la app: ${snap.error}'),
              ),
            ),
          );
        }
        if (!snap.hasData) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: temaCazaofertas(),
            home: const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  color: Caza.tinta,
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }
        // TiendasDe va por encima de MaterialApp para que la ficha y el panel
        // de acceso (rutas nuevas) también vean el estado.
        return ServiciosDeWeb(
          servicios: widget.servicios ?? _servicios,
          child: TiendasDe(
            estado: snap.data!,
            child: ServiciosReportesDe(
              servicios: _serviciosReportes,
              child: MaterialApp(
                title: 'Cazaofertas',
                debugShowCheckedModeBanner: false,
                theme: temaCazaofertas(),
                home: const _Raiz(),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Raiz extends StatefulWidget {
  const _Raiz();

  @override
  State<_Raiz> createState() => _RaizState();
}

class _RaizState extends State<_Raiz> {
  final _buscador = TextEditingController();
  int _vista = 0;
  bool _vozExplicada = false;
  StreamSubscription<void>? _suscripcionAvisos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_suscripcionAvisos == null) {
      final avisos = TiendasDe.of(context).avisos;
      if (avisos != null) {
        _suscripcionAvisos = avisos.abrirAlertas.listen((_) {
          if (mounted) _cambiarVista(2);
        });
      }
    }
  }

  @override
  void dispose() {
    unawaited(_suscripcionAvisos?.cancel());
    _buscador.dispose();
    super.dispose();
  }

  void _cambiarVista(int vista) {
    FocusScope.of(context).unfocus();
    // Cuenta exige sesión: si no la hay, se abre el acceso de una vez.
    if (vista == 3 && !TiendasDe.of(context).tieneSesion) {
      _abrirAcceso();
      return;
    }
    setState(() => _vista = vista);
  }

  Future<void> _abrirAcceso() async {
    final estado = TiendasDe.of(context);
    await mostrarAcceso(context);
    if (estado.tieneSesion && mounted) setState(() => _vista = 3);
  }

  Future<void> _escanear() async {
    final estado = TiendasDe.of(context);
    final codigo = await escanearCodigo(context);
    if (codigo == null || codigo.isEmpty || !mounted) return;
    _buscador.text = codigo;
    estado.buscar(codigo);
  }

  /// Búsqueda por voz: explica para qué se usa el micrófono (una vez por
  /// sesión) antes de que el sistema pida el permiso. Sin permiso o sin
  /// servicio de voz, se puede seguir escribiendo.
  Future<void> _dictar() async {
    final estado = TiendasDe.of(context);
    final voz = ServiciosDeWeb.of(context).voz;
    final mensajero = ScaffoldMessenger.of(context);
    void aviso(String texto) => mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texto), backgroundColor: Caza.tinta),
      );
    if (!_vozExplicada) {
      final sigue = await confirmar(
        context,
        titulo: 'Buscar por voz',
        mensaje: textoPropositoVoz,
        cancelar: 'Ahora no',
        aceptar: 'Continuar',
      );
      if (!sigue || !mounted) return;
      _vozExplicada = true;
    }
    if (!await voz.disponible()) {
      aviso(
        'La búsqueda por voz no está disponible o no diste el permiso. '
        'Puedes escribir el producto.',
      );
      return;
    }
    if (!mounted) return;
    aviso('Escuchando…');
    final texto = await voz.escuchar();
    mensajero.hideCurrentSnackBar();
    if (texto == null || texto.isEmpty) {
      aviso('No te escuchamos. Toca el micrófono e intenta de nuevo.');
      return;
    }
    final limpio = Validadores.recortar(texto, LimitesApp.busquedaMax);
    _buscador.text = limpio;
    estado.buscar(limpio);
  }

  void _abrirFicha(Producto producto) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: const Color(0x94180E11),
        pageBuilder: (context, animacion, secundaria) =>
            FichaPantalla(producto: producto),
        transitionsBuilder: (context, animacion, secundaria, hijo) {
          final curva = CurvedAnimation(parent: animacion, curve: Caza.raya);
          return SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.12),
              end: Offset.zero,
            ).animate(curva),
            child: FadeTransition(opacity: curva, child: hijo),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    return Scaffold(
      backgroundColor: Caza.papel,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Topbar(
              controlador: _buscador,
              alCambiar: estado.buscar,
              alIrAGuardados: () => _cambiarVista(1),
              alAbrirCuenta: _abrirAcceso,
              alEscanear: _escanear,
              alDictar: _dictar,
            ),
            const _AvisoSinRed(),
            Expanded(
              child: IndexedStack(
                index: _vista,
                children: [
                  _Inicio(
                    alAbrirFicha: _abrirFicha,
                    alBuscar: (texto) {
                      _buscador.text = texto;
                      estado.buscar(texto);
                    },
                  ),
                  _Guardados(alAbrirFicha: _abrirFicha),
                  _Alertas(alAbrirFicha: _abrirFicha),
                  _Cuenta(alAbrirAcceso: () => mostrarAcceso(context)),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _Tabbar(
        vista: _vista,
        alCambiar: _cambiarVista,
        guardados: estado.favoritos.length,
      ),
    );
  }
}

/// .topbar
class _Topbar extends StatelessWidget {
  const _Topbar({
    required this.controlador,
    required this.alCambiar,
    required this.alIrAGuardados,
    required this.alAbrirCuenta,
    required this.alEscanear,
    required this.alDictar,
  });

  final TextEditingController controlador;
  final ValueChanged<String> alCambiar;
  final VoidCallback alIrAGuardados;
  final VoidCallback alAbrirCuenta;
  final VoidCallback alEscanear;
  final VoidCallback alDictar;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final guardados = estado.favoritos.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: const BoxDecoration(
        color: Caza.tarjeta,
        border: Border(bottom: BorderSide(color: Caza.linea)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A1C1B18),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: Color(0x0F1C1B18),
            blurRadius: 26,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Caza.tarjeta,
                borderRadius: BorderRadius.circular(Caza.r),
                border: Border.all(color: Caza.linea, width: 1.5),
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 13, right: 6),
                    child: Icon(
                      Icons.search_rounded,
                      size: 17,
                      color: Caza.muted,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controlador,
                      onChanged: alCambiar,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(
                        fontFamily: Caza.ui,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.2,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Buscar',
                        contentPadding: EdgeInsets.zero,
                        isCollapsed: true,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('buscar-voz'),
                    onPressed: alDictar,
                    tooltip: 'Buscar con la voz',
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    color: Caza.muted,
                    icon: const Icon(Icons.mic_none_rounded),
                  ),
                  IconButton(
                    onPressed: alEscanear,
                    tooltip: 'Leer código de barras',
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    color: Caza.muted,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controlador,
                    builder: (context, valor, hijo) {
                      if (valor.text.isEmpty) return const SizedBox(width: 7);
                      return IconButton(
                        onPressed: () {
                          controlador.clear();
                          alCambiar('');
                        },
                        visualDensity: VisualDensity.compact,
                        iconSize: 15,
                        color: Caza.muted,
                        icon: const Icon(Icons.close_rounded),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _AccionTop(
            icono: Icons.favorite_border_rounded,
            texto: 'Guardados',
            contador: guardados,
            alTocar: alIrAGuardados,
          ),
          if (estado.sesion != null)
            _AccionTop(
              icono: Icons.logout_rounded,
              texto: 'Salir',
              alTocar: () async {
                final mensajero = ScaffoldMessenger.of(context);
                await estado.cerrarSesion();
                mensajero.showSnackBar(
                  const SnackBar(
                    content: Text('Sesión cerrada.'),
                    backgroundColor: Caza.tinta,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          _AccionTop(
            icono: Icons.person_outline_rounded,
            texto: estado.sesion?.nombre.isNotEmpty == true
                ? estado.sesion!.nombre
                : (estado.sesion != null ? estado.sesion!.correo : 'Ingresa'),
            alTocar: alAbrirCuenta,
          ),
        ],
      ),
    );
  }
}

class _AccionTop extends StatelessWidget {
  const _AccionTop({
    required this.icono,
    required this.texto,
    required this.alTocar,
    this.contador = 0,
  });

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;
  final int contador;

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final conTexto = ancho >= 420;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(Caza.rSm),
      child: InkWell(
        onTap: alTocar,
        borderRadius: BorderRadius.circular(Caza.rSm),
        child: SizedBox(
          height: 46,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: conTexto ? 10 : 8),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icono, size: 20, color: Caza.tinta),
                    if (contador > 0)
                      Positioned(
                        top: -6,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Caza.amarillo,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$contador',
                            style: const TextStyle(
                              fontFamily: Caza.ui,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Caza.tinta,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (conTexto) ...[
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 82),
                    child: Text(
                      texto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: Caza.ui,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                        color: Caza.tinta,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// .tabbar
class _Tabbar extends StatelessWidget {
  const _Tabbar({
    required this.vista,
    required this.alCambiar,
    required this.guardados,
  });

  final int vista;
  final ValueChanged<int> alCambiar;
  final int guardados;

  static const _tabs = [
    ('search', 'Buscar'),
    ('heart', 'Guardados'),
    ('bell', 'Alertas'),
    ('user', 'Cuenta'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF5FBFAF6),
        border: Border(top: BorderSide(color: Caza.linea)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => alCambiar(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              iconoDe(_tabs[i].$1),
                              size: 21,
                              color: vista == i ? Caza.tinta : Caza.muted,
                            ),
                            if (i == 1 && guardados > 0)
                              Positioned(
                                top: -5,
                                right: -9,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Caza.amarillo,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$guardados',
                                    style: const TextStyle(
                                      fontFamily: Caza.ui,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: Caza.tinta,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _tabs[i].$2,
                          style: TextStyle(
                            fontFamily: Caza.ui,
                            fontSize: 10,
                            fontWeight:
                                vista == i ? FontWeight.w700 : FontWeight.w500,
                            color: vista == i ? Caza.tinta : Caza.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// #vista-inicio
class _Inicio extends StatelessWidget {
  const _Inicio({required this.alAbrirFicha, required this.alBuscar});

  final ValueChanged<Producto> alAbrirFicha;
  final ValueChanged<String> alBuscar;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final base = estado.listaBase;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SeccionCab(
                titulo: 'Cazaofertas',
                estilo: Caza.titulo,
                dato: '',
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Compara precios entre tiendas y guarda lo que te interesa.',
                        style: Caza.heroSub,
                      ),
                    ),
                  ],
                ),
              ),
              SeccionCab(
                titulo: 'OFERTAS',
                dato: base.length == 1
                    ? '1 producto'
                    : '${base.length} productos',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 10.5,
                      height: 1.5,
                      color: Caza.muted,
                    ),
                    children: [
                      TextSpan(text: 'Ofertas de la comunidad de '),
                      TextSpan(
                        text: 'Promodescuentos',
                        style: TextStyle(
                          color: Caza.tinta,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      TextSpan(
                        text:
                            '. Cada oferta abre su publicación original; los precios pueden cambiar.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        if (base.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Vacio(
              icono: 'search',
              texto: 'No encontramos productos con “${estado.consulta}”.',
              accion: CazaBoton(
                texto: 'Limpiar filtros',
                tipo: TipoBoton.fantasma,
                sm: true,
                alTocar: () => alBuscar(''),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.66,
              ),
              delegate: SliverChildBuilderDelegate((context, indice) {
                final producto = base[indice % base.length];
                return TarjetaProducto(
                  key: ValueKey('tarjeta-${producto.id}-$indice'),
                  producto: producto,
                  guardado: estado.esFavorito(producto),
                  alAbrir: () => alAbrirFicha(producto),
                  alGuardar: () => alternarGuardadoConAcceso(context, producto),
                );
              }, childCount: base.length),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

/// #vista-favoritos (sincronizada con favoritos/{id} en Cloud Firestore, H-04)
class _Guardados extends StatelessWidget {
  const _Guardados({required this.alAbrirFicha});

  final ValueChanged<Producto> alAbrirFicha;

  Future<void> _confirmarQuitar(
    BuildContext context,
    CazaEstado estado,
    ItemGuardado item,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Caza.papel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Caza.r),
        ),
        title: const Text(
          'Quitar de guardados',
          style: TextStyle(
            fontFamily: Caza.ui,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Caza.tinta,
          ),
        ),
        content: Text(
          '¿Quieres quitar “${item.nombre}” de tus guardados?',
          style: const TextStyle(
            fontFamily: Caza.ui,
            fontSize: 13,
            color: Caza.muted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancelar',
              style: TextStyle(fontFamily: Caza.ui, color: Caza.muted),
            ),
          ),
          CazaBoton(
            texto: 'Quitar',
            sm: true,
            alTocar: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (confirmar != true || !context.mounted) return;
    final error = await estado.quitarFavoritoPorId(item.favorito.id);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Caza.tinta),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final items = estado.itemsGuardados;
    return ListView(
      children: [
        SeccionCab(titulo: 'FAVORITOS', dato: '${items.length} guardados'),
        if (!estado.tieneSesion)
          Vacio(
            icono: 'heart',
            texto:
                'Inicia sesión para ver y sincronizar tus productos guardados en todos tus dispositivos.',
            accion: CazaBoton(
              texto: 'Iniciar sesión',
              sm: true,
              alTocar: () => mostrarAcceso(context),
            ),
          )
        else if (estado.cargandoNube && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: CircularProgressIndicator(
                color: Caza.tinta,
                strokeWidth: 2,
              ),
            ),
          )
        else if (estado.errorNube != null && items.isEmpty)
          Vacio(
            icono: 'heart',
            texto: estado.errorNube!,
            accion: CazaBoton(
              texto: 'Reintentar',
              tipo: TipoBoton.fantasma,
              sm: true,
              alTocar: estado.recargarNube,
            ),
          )
        else if (items.isEmpty)
          const Vacio(icono: 'heart', texto: 'Aún no guardas productos.')
        else
          for (final item in items)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: FilaLista(
                hijo: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Caza.rSm),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: ImagenProducto(src: item.img),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Caza.filaTitulo,
                          ),
                          Text(item.tienda, style: Caza.filaSub),
                          Text(
                            Formato.pesos(item.precioCentavos),
                            style: const TextStyle(
                              fontFamily: Caza.ui,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: Caza.tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.producto != null)
                      IconoMini(
                        icono: 'flecha',
                        etiqueta: 'Ver ficha',
                        alTocar: () => alAbrirFicha(item.producto!),
                      ),
                    IconoMini(
                      icono: 'x',
                      etiqueta: 'Quitar de favoritos',
                      alTocar: () => _confirmarQuitar(context, estado, item),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// #vista-alertas (sincronizada con alertas/{uid}_0..49 en Cloud Firestore, C-21)
class _Alertas extends StatelessWidget {
  const _Alertas({required this.alAbrirFicha});

  final ValueChanged<Producto> alAbrirFicha;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final alertas = estado.alertas;
    return ListView(
      children: [
        SeccionCab(titulo: 'ALERTAS', dato: '${alertas.length} alertas'),
        if (!estado.tieneSesion)
          Vacio(
            icono: 'bell',
            texto:
                'Inicia sesión para guardar alertas de precio y recibir avisos cuando bajen.',
            accion: CazaBoton(
              texto: 'Iniciar sesión',
              sm: true,
              alTocar: () => mostrarAcceso(context),
            ),
          )
        else ...[
          if (!estado.correoVerificado)
            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Caza.arena,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Caza.linea),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Verifica tu correo para crear o editar alertas',
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Caza.tinta,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Abre el enlace que enviamos a tu correo y luego pulsa «Ya lo verifiqué».',
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 11.5,
                      height: 1.4,
                      color: Caza.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CazaBoton(
                        texto: 'Ya lo verifiqué',
                        sm: true,
                        alTocar: () async {
                          final mensajero = ScaffoldMessenger.of(context);
                          try {
                            final ok = await estado.comprobarVerificacion();
                            mensajero.showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Correo verificado. Ya puedes guardar alertas.'
                                      : 'Aún aparece sin verificar. Revisa tu bandeja de entrada.',
                                ),
                                backgroundColor: Caza.tinta,
                              ),
                            );
                          } catch (e) {
                            mensajero.showSnackBar(
                              SnackBar(
                                content: Text(Auth.mensajeDeFalla(e)),
                                backgroundColor: Caza.tinta,
                              ),
                            );
                          }
                        },
                      ),
                      CazaBoton(
                        texto: 'Reenviar correo',
                        tipo: TipoBoton.fantasma,
                        sm: true,
                        alTocar: () async {
                          final mensajero = ScaffoldMessenger.of(context);
                          try {
                            await estado.reenviarVerificacion();
                            mensajero.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Te enviamos otro correo de verificación.',
                                ),
                                backgroundColor: Caza.tinta,
                              ),
                            );
                          } catch (e) {
                            mensajero.showSnackBar(
                              SnackBar(
                                content: Text(Auth.mensajeDeFalla(e)),
                                backgroundColor: Caza.tinta,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (estado.cargandoNube && alertas.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(
                  color: Caza.tinta,
                  strokeWidth: 2,
                ),
              ),
            )
          else if (estado.errorNube != null && alertas.isEmpty)
            Vacio(
              icono: 'bell',
              texto: estado.errorNube!,
              accion: CazaBoton(
                texto: 'Reintentar',
                tipo: TipoBoton.fantasma,
                sm: true,
                alTocar: estado.recargarNube,
              ),
            )
          else if (alertas.isEmpty)
            const Vacio(
              icono: 'bell',
              texto: 'Crea una alerta desde la ficha de un producto.',
            )
          else
            for (final alerta in alertas)
              Builder(
                builder: (context) {
                  final producto = estado.productoParaAlerta(alerta);
                  final alcanzado = producto != null &&
                      producto.precioMin <= alerta.objetivoCentavos;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                    child: FilaLista(
                      hijo: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(Caza.rSm),
                            child: SizedBox(
                              width: 54,
                              height: 54,
                              child: ImagenProducto(src: producto?.img ?? ''),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: InkWell(
                              onTap: producto == null
                                  ? null
                                  : () => alAbrirFicha(producto),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    producto?.nombre ?? alerta.termino,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Caza.filaTitulo,
                                  ),
                                  Text(
                                    'Precio objetivo ${Formato.pesos(alerta.objetivoCentavos)}',
                                    style: Caza.filaSub,
                                  ),
                                  const SizedBox(height: 4),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Etiqueta(
                                      texto: alcanzado
                                          ? 'Precio alcanzado'
                                          : (alerta.activa
                                              ? 'Activa'
                                              : 'Pausada'),
                                      alcanzado: alcanzado,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Interruptor(
                            activo: alerta.activa,
                            alTocar: () async {
                              final mensajero = ScaffoldMessenger.of(context);
                              final error = await estado.alternarAlerta(alerta);
                              if (error != null) {
                                mensajero.showSnackBar(
                                  SnackBar(
                                    content: Text(error),
                                    backgroundColor: Caza.tinta,
                                  ),
                                );
                              }
                            },
                          ),
                          IconoMini(
                            icono: 'x',
                            etiqueta: 'Borrar alerta',
                            alTocar: () async {
                              final mensajero = ScaffoldMessenger.of(context);
                              final error = await estado.borrarAlerta(
                                alerta.id,
                              );
                              if (error != null) {
                                mensajero.showSnackBar(
                                  SnackBar(
                                    content: Text(error),
                                    backgroundColor: Caza.tinta,
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

/// #vista-perfil
class _Cuenta extends StatelessWidget {
  const _Cuenta({required this.alAbrirAcceso});

  final VoidCallback alAbrirAcceso;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final sesion = estado.sesion;
    final avisos = estado.avisos;
    return ListView(
      children: [
        const SeccionCab(titulo: 'CUENTA'),
        if (sesion == null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Caza.linea),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Inicia sesión',
                  style: TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: Caza.tinta,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Tu cuenta la gestiona Firebase Auth. Tus guardados y alertas se sincronizan en la nube para verlos en cualquier dispositivo.',
                  style: TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 12,
                    height: 1.5,
                    color: Caza.muted,
                  ),
                ),
                const SizedBox(height: 14),
                CazaBoton(
                  texto: 'Entrar',
                  bloque: true,
                  alTocar: alAbrirAcceso,
                ),
              ],
            ),
          )
        else ...[
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Caza.tinta,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2B2A26),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: Caza.amarillo,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  sesion.nombre.isNotEmpty ? sesion.nombre : sesion.correo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sesion.correo,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 11.5,
                    color: Color(0x8CFFFFFF),
                  ),
                ),
                const SizedBox(height: 10),
                Etiqueta(
                  texto: sesion.correoVerificado
                      ? 'Correo verificado'
                      : 'Correo sin verificar',
                  alcanzado: sesion.correoVerificado,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _CajaStat(
                  valor: '${estado.favoritos.length}',
                  etiqueta: 'GUARDADOS',
                ),
                const SizedBox(width: 8),
                _CajaStat(
                  valor: '${estado.alertas.length}',
                  etiqueta: 'ALERTAS',
                ),
                const SizedBox(width: 8),
                _CajaStat(
                  valor: '${estado.catalogo.length}',
                  etiqueta: 'PRODUCTOS',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!sesion.correoVerificado) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: CazaBoton(
                texto: 'Ya verifiqué mi correo',
                bloque: true,
                alTocar: () async {
                  final mensajero = ScaffoldMessenger.of(context);
                  try {
                    final ok = await estado.comprobarVerificacion();
                    mensajero.showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Correo verificado. Ya puedes guardar alertas.'
                              : 'Aún aparece sin verificar. Abre primero el enlace del correo.',
                        ),
                        backgroundColor: Caza.tinta,
                      ),
                    );
                  } catch (e) {
                    mensajero.showSnackBar(
                      SnackBar(
                        content: Text(Auth.mensajeDeFalla(e)),
                        backgroundColor: Caza.tinta,
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: CazaBoton(
                texto: 'Reenviar correo de verificación',
                tipo: TipoBoton.fantasma,
                bloque: true,
                alTocar: () async {
                  final mensajero = ScaffoldMessenger.of(context);
                  try {
                    await estado.reenviarVerificacion();
                    mensajero.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Te enviamos otro correo de verificación.',
                        ),
                        backgroundColor: Caza.tinta,
                      ),
                    );
                  } catch (e) {
                    mensajero.showSnackBar(
                      SnackBar(
                        content: Text(Auth.mensajeDeFalla(e)),
                        backgroundColor: Caza.tinta,
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
          ],
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Caza.linea)),
            ),
            child: Column(
              children: [
                if (avisos != null)
                  ListenableBuilder(
                    listenable: avisos,
                    builder: (context, _) => _Opcion(
                      icono: 'bell',
                      titulo: 'Avisos push de alertas',
                      detalle: avisos.activos
                          ? 'Activos: te avisamos cada 30 min si una oferta llega a tu objetivo.'
                          : 'Recibe notificaciones en tu teléfono cuando baje una alerta.',
                      control: Interruptor(
                        activo: avisos.activos,
                        alTocar: () async {
                          if (avisos.activos) {
                            await avisos.desactivar();
                          } else {
                            await pedirAvisosExplicado(context, avisos);
                          }
                        },
                      ),
                    ),
                  ),
                const _Opcion(
                  icono: 'privacidad',
                  titulo: 'Privacidad y nube',
                  detalle:
                      'La cuenta la gestiona Firebase Auth y la sesión se protege en almacenamiento seguro. Guardados y alertas se sincronizan en Cloud Firestore.',
                ),
                _Opcion(
                  icono: 'salir',
                  titulo: 'Cerrar sesión',
                  detalle: 'Vuelve a la vista pública.',
                  flecha: true,
                  alTocar: () => unawaited(estado.cerrarSesion()),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: BloqueAjustes(),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 18, 14, 24),
            child: Text(
              'Cazaofertas $versionVisible · móvil',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Caza.ui,
                fontSize: 10.5,
                color: Caza.muted,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _CajaStat extends StatelessWidget {
  const _CajaStat({required this.valor, required this.etiqueta});

  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          border: Border.all(color: Caza.linea),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              valor,
              style: const TextStyle(
                fontFamily: Caza.ui,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: Caza.tinta,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              etiqueta,
              style: const TextStyle(
                fontFamily: Caza.ui,
                fontSize: 9,
                letterSpacing: 0.8,
                color: Caza.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.titulo,
    required this.detalle,
    this.alTocar,
    this.flecha = false,
    this.control,
  });

  final String icono;
  final String titulo;
  final String detalle;
  final VoidCallback? alTocar;
  final bool flecha;
  final Widget? control;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Caza.linea)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Caza.arena,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(iconoDe(icono), size: 17, color: Caza.tinta),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Caza.tinta,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detalle,
                    style: const TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 10.5,
                      height: 1.4,
                      color: Caza.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (control != null) ...[
              const SizedBox(width: 8),
              control!,
            ] else if (flecha)
              const Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: Caza.muted,
              ),
          ],
        ),
      ),
    );
  }
}

/// Franja de "sin conexión" debajo del buscador (F7), igual que en la web.
class _AvisoSinRed extends StatefulWidget {
  const _AvisoSinRed();

  @override
  State<_AvisoSinRed> createState() => _AvisoSinRedState();
}

class _AvisoSinRedState extends State<_AvisoSinRed> {
  late final StreamSubscription<List<ConnectivityResult>> _suscripcion;
  bool _sinRed = false;

  @override
  void initState() {
    super.initState();
    _suscripcion = Connectivity().onConnectivityChanged.listen((estado) {
      final sinRed = estado.every((r) => r == ConnectivityResult.none);
      if (sinRed != _sinRed && mounted) setState(() => _sinRed = sinRed);
    });
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_sinRed) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: Caza.amarillo,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: const Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 15, color: Caza.tinta),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sin conexión. Se muestran las ofertas guardadas.',
              style: TextStyle(
                fontFamily: Caza.ui,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Caza.tinta,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
