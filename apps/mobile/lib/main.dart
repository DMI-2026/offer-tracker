import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ajustes/servicio_permisos.dart';
import 'alertas/repositorio_alertas.dart';
import 'busqueda/repositorio_productos.dart';
import 'busqueda/repositorio_productos_con_cache.dart';
import 'busqueda/servicio_cercania.dart';
import 'busqueda/servicio_conectividad.dart';
import 'busqueda/servicio_voz.dart';
import 'capacidades/servicios_capacidades.dart';
import 'core/api_url.dart';
import 'core/app_check.dart';
import 'diseno/preferencias_tema.dart';
import 'diseno/tema_app.dart';
import 'favoritos/repositorio_favoritos.dart';
import 'firebase_options.dart';
import 'notificaciones/servicio_avisos_push.dart';
import 'notificaciones/servicio_notificaciones.dart';
import 'nube/firestore_ofertas_repository.dart';
import 'nube/repositorio_ofertas_nube.dart';
import 'onboarding/onboarding_page.dart';
import 'onboarding/preferencias_onboarding.dart';
import 'reportes/repositorio_reportes.dart';
import 'sesion/auth_repository.dart';
import 'sesion/firebase_auth_repository.dart';
import 'sesion/puerta_sesion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await activarAppCheck();
  final base = resolverUrlApi(
    const String.fromEnvironment('API_BASE_URL'),
    depuracion: kDebugMode,
  );
  if (base == urlApiInvalida) {
    debugPrint('API_BASE_URL inválida: las búsquedas en línea se omiten.');
  }
  final notificaciones = ServicioNotificacionesLocal();
  await notificaciones.inicializar();
  // Avisos push de alertas (FCM): solo en Android e iOS.
  final avisos = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)
      ? ServicioAvisosPush(
          mensajeria: MensajeriaFirebase(),
          registro: FirestoreRegistroDispositivos(),
          permisos: ServicioPermisosDispositivo(),
          mostrador: notificaciones,
          preferencias: PreferenciasAvisosLocales(),
        )
      : null;

  final capacidades = ServiciosCapacidades();
  runApp(
    CazaofertasApp(
      repositorio: RepositorioProductosConCache(RepositorioProductosHttp(base)),
      conectividad: ServicioConectividadDispositivo(),
      servicioVoz: ServicioVozDispositivo(),
      cercania: ServicioCercania(ubicacion: capacidades.ubicacion),
      authRepository: FirebaseAuthRepository(),
      repositorioOfertasNube: FirestoreOfertasRepository(),
      repositorioFavoritos: FirestoreFavoritosRepository(),
      repositorioAlertas: FirestoreAlertasRepository(),
      repositorioReportes: FirestoreReportesRepository(),
      capacidades: capacidades,
      preferenciasTema: PreferenciasTemaLocales(),
      preferenciasOnboarding: PreferenciasOnboardingLocales(),
      notificaciones: notificaciones,
      avisos: avisos,
    ),
  );
}

class CazaofertasApp extends StatefulWidget {
  const CazaofertasApp({
    super.key,
    required this.repositorio,
    required this.authRepository,
    required this.repositorioOfertasNube,
    required this.preferenciasTema,
    required this.preferenciasOnboarding,
    this.repositorioFavoritos,
    this.repositorioAlertas,
    this.repositorioReportes,
    this.capacidades,
    this.conectividad,
    this.servicioVoz,
    this.cercania,
    this.notificaciones,
    this.avisos,
  });
  final RepositorioProductos repositorio;
  final ServicioConectividad? conectividad;
  final ServicioVoz? servicioVoz;
  final ServicioCercania? cercania;
  final AuthRepository authRepository;
  final RepositorioOfertasNube repositorioOfertasNube;
  final RepositorioFavoritos? repositorioFavoritos;
  final RepositorioAlertas? repositorioAlertas;
  final RepositorioReportes? repositorioReportes;
  final ServiciosCapacidades? capacidades;
  final PreferenciasTema preferenciasTema;
  final PreferenciasOnboarding preferenciasOnboarding;
  final ServicioNotificaciones? notificaciones;
  final ServicioAvisosPush? avisos;

  @override
  State<CazaofertasApp> createState() => _CazaofertasAppState();
}

class _CazaofertasAppState extends State<CazaofertasApp> {
  Brightness _brillo = Brightness.light;
  bool? _onboardingVisto;

  @override
  void initState() {
    super.initState();
    _cargarPreferencias();
  }

  Future<void> _cargarPreferencias() async {
    final brillo = await widget.preferenciasTema.leer();
    final visto = await widget.preferenciasOnboarding.yaVisto();
    if (!mounted) return;
    setState(() {
      _brillo = brillo;
      _onboardingVisto = visto;
    });
  }

  Future<void> _cambiarTema(Brightness brillo) async {
    await widget.preferenciasTema.guardar(brillo);
    if (mounted) setState(() => _brillo = brillo);
  }

  @override
  Widget build(BuildContext context) {
    if (_onboardingVisto == null) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    final temaClaro = crearTemaApp(brightness: Brightness.light);
    final temaOscuro = crearTemaApp(brightness: Brightness.dark);
    return MaterialApp(
      title: 'Cazaofertas',
      debugShowCheckedModeBanner: false,
      theme: temaClaro,
      darkTheme: temaOscuro,
      themeMode: _brillo == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      home: _onboardingVisto!
          ? PuertaSesion(
              authRepository: widget.authRepository,
              repositorioProductos: widget.repositorio,
              conectividad: widget.conectividad,
              servicioVoz: widget.servicioVoz,
              cercania: widget.cercania,
              repositorioOfertasNube: widget.repositorioOfertasNube,
              repositorioFavoritos: widget.repositorioFavoritos,
              repositorioAlertas: widget.repositorioAlertas,
              repositorioReportes: widget.repositorioReportes,
              capacidades: widget.capacidades,
              brillo: _brillo,
              onCambiarTema: _cambiarTema,
              notificaciones: widget.notificaciones,
              avisos: widget.avisos,
            )
          : OnboardingPage(
              preferencias: widget.preferenciasOnboarding,
              alTerminar: () => setState(() => _onboardingVisto = true),
            ),
    );
  }
}
