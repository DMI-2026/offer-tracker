import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/capacidades/servicios_capacidades.dart';
import 'package:cazaofertas/diseno/preferencias_tema.dart';
import 'package:cazaofertas/main.dart';
import 'package:cazaofertas/onboarding/preferencias_onboarding.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayudas/fakes_firebase.dart';
import '../capacidades/fakes_capacidades.dart';
import '../reportes/fakes_reportes.dart';

/// #52: la navegación de AppShell (pestañas y saltos desde Inicio).
class _Repositorio implements RepositorioProductos {
  final consultas = <String>[];

  @override
  Future<List<Oferta>> buscar(String consulta) async {
    consultas.add(consulta);
    return [Oferta('Tienda A', 45025, 'MXN', DateTime(2026, 11, 11, 13, 30))];
  }
}

class _RepositorioConNombre implements RepositorioProductos {
  @override
  Future<List<Oferta>> buscar(String consulta) async => [
        Oferta('Amazon', 49950, 'MXN', DateTime(2026, 11, 11), '',
            'Audífonos Sony WH-CH520'),
      ];
}

class _Alertas implements RepositorioAlertas {
  final uids = <String>[];

  @override
  Future<List<AlertaGuardada>> listar(String uid) async {
    uids.add(uid);
    return const [
      AlertaGuardada(
        id: 'a1',
        uid: 'uid-prueba',
        termino: 'Monitor 27',
        objetivoCentavos: 299900,
        activa: true,
        creado: '2026-12-05T10:00:00.000Z',
      ),
    ];
  }

  @override
  Future<void> crear(AlertaGuardada alerta) async {}
  @override
  Future<void> actualizar(AlertaGuardada alerta) async {}
  @override
  Future<void> borrar(String id) async {}
}

void main() {
  late _Repositorio repositorio;
  late _Alertas alertas;

  Future<void> montar(WidgetTester tester) async {
    repositorio = _Repositorio();
    alertas = _Alertas();
    await tester.pumpWidget(
      CazaofertasApp(
        repositorio: repositorio,
        authRepository: AuthRepositoryFake(
          inicial: const UsuarioSesion(
            id: 'uid-prueba',
            correo: 'jose@utez.edu.mx',
            nombre: 'José',
            correoVerificado: true,
          ),
        ),
        repositorioOfertasNube: OfertasNubeFake(),
        repositorioAlertas: alertas,
        preferenciasTema: PreferenciasTemaMemoria(),
        preferenciasOnboarding: PreferenciasOnboardingMemoria(visto: true),
      ),
    );
    await esperar(tester);
  }

  int seleccionada(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  testWidgets('sin reportes hay cinco pestañas y empieza en Inicio',
      (tester) async {
    await montar(tester);

    final barra = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(
      barra.destinations
          .map((d) => (d as NavigationDestination).label)
          .toList(),
      ['Inicio', 'Buscar', 'Favoritos', 'Alertas', 'Cuenta'],
    );
    expect(seleccionada(tester), 0);
    expect(find.text('CAZAOFERTAS'), findsOneWidget);
  });

  testWidgets('cada pestaña muestra su página', (tester) async {
    await montar(tester);

    for (final (indice, pestana) in [
      (1, 'Buscar'),
      (2, 'Favoritos'),
      (3, 'Alertas'),
      (4, 'Cuenta'),
      (0, 'Inicio'),
    ]) {
      await tester.tap(find.text(pestana).last);
      await esperar(tester);
      expect(seleccionada(tester), indice, reason: pestana);
    }
    expect(find.text('CAZAOFERTAS'), findsOneWidget);
  });

  testWidgets('una categoría de Inicio abre Buscar con su término',
      (tester) async {
    await montar(tester);

    // En la pantalla de prueba (800x600) las categorías quedan bajo la barra.
    await tester.ensureVisible(find.text('Gaming'));
    await tester.pump();
    await tester.tap(find.text('Gaming'));
    await esperar(tester);

    expect(seleccionada(tester), 1);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'control',
    );
    expect(repositorio.consultas, contains('control'));
    expect(find.text('Tienda A'), findsOneWidget);
  });

  testWidgets(
      '#108 «Reportar esta oferta» abre Reportes con producto, tienda y '
      'precio', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CazaofertasApp(
        repositorio: _RepositorioConNombre(),
        authRepository: AuthRepositoryFake(
          inicial: const UsuarioSesion(
            id: 'uid-prueba',
            correo: 'jose@utez.edu.mx',
            nombre: 'José',
            correoVerificado: true,
          ),
        ),
        repositorioOfertasNube: OfertasNubeFake(),
        repositorioAlertas: _Alertas(),
        repositorioReportes: RepositorioReportesFalso(),
        capacidades: ServiciosCapacidades(
          foto: FotoFalsa(),
          almacenFotos: AlmacenFotosFalso(),
          ubicacion: UbicacionFalsa(),
          biometria: BiometriaFalsa(hayBiometria: false),
          qr: QrFalso(),
          compartir: CompartirFalso(),
          contacto: ContactoFalso(),
        ),
        preferenciasTema: PreferenciasTemaMemoria(),
        preferenciasOnboarding: PreferenciasOnboardingMemoria(visto: true),
      ),
    );
    await esperar(tester);

    await tester.tap(find.text('Audio'));
    await esperar(tester);
    await tester.tap(find.text('Amazon'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('detalle-reportar')),
      200,
    );
    await tester.tap(find.byKey(const Key('detalle-reportar')));
    await tester.pumpAndSettle();

    expect(seleccionada(tester), 5);
    String campo(String clave) =>
        tester.widget<TextField>(find.byKey(Key(clave))).controller!.text;
    expect(campo('reporte-producto'), 'Audífonos Sony WH-CH520');
    expect(campo('reporte-tienda'), 'Amazon');
    expect(campo('reporte-precio'), '499.50');

    // Al volver por la barra, el formulario ya no se rellena solo.
    await tester.tap(find.text('Inicio').last);
    await esperar(tester);
    await tester.tap(find.text('Reportes').last);
    await tester.pumpAndSettle();
    expect(campo('reporte-producto'), isEmpty);
  });

  testWidgets('«Mis alertas» en Inicio abre la pestaña Alertas',
      (tester) async {
    await montar(tester);

    await tester.tap(find.byTooltip('Mis alertas'));
    await esperar(tester);

    expect(seleccionada(tester), 3);
    // La pestaña usa el repositorio inyectado con el uid de la sesión.
    expect(alertas.uids, ['uid-prueba']);
    expect(find.text('Monitor 27'), findsOneWidget);
  });
}

/// Deja terminar la transición entre páginas y la carga de datos.
Future<void> esperar(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}
