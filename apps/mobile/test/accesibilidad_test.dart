// Guías de accesibilidad de Flutter en cada pestaña (#53): objetivos táctiles
// de al menos 48 dp, todo lo tocable con nombre y contraste de texto.
import 'package:cazaofertas/ajustes/ajustes_controller.dart';
import 'package:cazaofertas/ajustes/ajustes_page.dart';
import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/alertas/alertas_controller.dart';
import 'package:cazaofertas/alertas/alertas_page.dart';
import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/diseno/tema_app.dart';
import 'package:cazaofertas/favoritos/favorito_guardado.dart';
import 'package:cazaofertas/ficha/detalle_oferta_page.dart';
import 'package:cazaofertas/favoritos/favoritos_controller.dart';
import 'package:cazaofertas/favoritos/favoritos_page.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/diseno/preferencias_tema.dart';
import 'package:cazaofertas/main.dart';
import 'package:cazaofertas/onboarding/preferencias_onboarding.dart';
import 'package:cazaofertas/reportes/reporte.dart';
import 'package:cazaofertas/reportes/reportes_controller.dart';
import 'package:cazaofertas/reportes/reportes_page.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajustes/ayudas_falsas.dart';
import 'ayudas/fakes_firebase.dart';
import 'capacidades/fakes_capacidades.dart';
import 'reportes/fakes_reportes.dart';

class _Repositorio implements RepositorioProductos {
  @override
  Future<List<Oferta>> buscar(String consulta) async => [
        Oferta('Tienda A', 45025, 'MXN', DateTime(2026, 11, 11, 13, 30)),
        Oferta('Tienda B', 47900, 'MXN', DateTime(2026, 11, 11, 13, 30)),
      ];
}

class _Alertas implements RepositorioAlertas {
  final _datos = [
    const AlertaGuardada(
      id: 'a1',
      uid: 'u1',
      termino: 'Audífonos',
      objetivoCentavos: 99900,
      activa: true,
      creado: '2026-12-05T10:00:00.000Z',
    ),
  ];

  @override
  Future<List<AlertaGuardada>> listar(String uid) async => _datos;
  @override
  Future<void> crear(AlertaGuardada alerta) async {}
  @override
  Future<void> actualizar(AlertaGuardada alerta) async {}
  @override
  Future<void> borrar(String id) async {}
}

Future<void> _montar(WidgetTester tester) async {
  await tester.pumpWidget(
    CazaofertasApp(
      repositorio: _Repositorio(),
      authRepository: AuthRepositoryFake(
        inicial: const UsuarioSesion(
          id: 'uid-prueba',
          correo: 'jose@utez.edu.mx',
          nombre: 'José',
          correoVerificado: true,
        ),
      ),
      repositorioOfertasNube: OfertasNubeFake(),
      preferenciasTema: PreferenciasTemaMemoria(),
      preferenciasOnboarding: PreferenciasOnboardingMemoria(visto: true),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _irA(WidgetTester tester, String pestana) async {
  await tester.tap(find.text(pestana).last);
  // Cada pestaña carga sus datos al entrar; se dejan terminar la carga y las
  // animaciones de color que dispara antes de medir el contraste.
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _cumpleGuias(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  testWidgets('Inicio cumple las guías', (tester) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester);
    await _cumpleGuias(tester);
    _esBoton(tester, find.byKey(const Key('categoria-audio')));
    for (final clave in ['inicio-consejo-alertas']) {
      await tester.scrollUntilVisible(find.byKey(Key(clave)), 200,
          scrollable: find.byType(Scrollable).first);
      _esBoton(tester, find.byKey(Key(clave)));
    }
    await tester.pump(const Duration(seconds: 1));
    await _cumpleGuias(tester);
    semantica.dispose();
  });

  testWidgets('Buscar con resultados cumple las guías', (tester) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester);
    await _irA(tester, 'Buscar');
    await tester.enterText(find.byType(TextField), 'audifonos');
    // Espera el antirrebote y la transición de opacidad: con opacidad 0 la
    // lista no tiene semántica y las guías no la medirían.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Tienda A'), findsOneWidget);
    _esBoton(
        tester,
        find.ancestor(
            of: find.text('Tienda A'), matching: find.byType(InkWell)));
    await _cumpleGuias(tester);
    semantica.dispose();
  });

  for (final brillo in Brightness.values) {
    testWidgets('Favoritos con datos cumple las guías (${brillo.name})', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      final controller = FavoritosController(
        repositorio: RepositorioFavoritosMemoria(
          iniciales: const [
            FavoritoGuardado(
              id: 'fav-1',
              uid: 'u1',
              producto: 'Audífonos Bluetooth',
              tienda: 'Mercado Libre',
              precioCentavos: 45000,
              moneda: 'MXN',
              creado: '2026-11-28T10:00:00.000Z',
            ),
          ],
        ),
        uid: 'u1',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: crearTemaApp(brightness: brillo),
          home: FavoritosPage(
            uid: 'u1',
            controller: controller,
            irABuscar: () {},
            irABuscarTermino: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Audífonos Bluetooth'), findsOneWidget);
      _esBoton(tester, find.byKey(const Key('favorito-fav-1')));
      await _cumpleGuias(tester);
      semantica.dispose();
    });

    testWidgets('Alertas con datos cumple las guías (${brillo.name})', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      final controller = AlertasController(repositorio: _Alertas(), uid: 'u1');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: crearTemaApp(brightness: brillo),
          home: AlertasPage(uid: 'u1', controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Audífonos'), findsOneWidget);
      await _cumpleGuias(tester);
      semantica.dispose();
    });
  }

  for (final pestana in ['Favoritos', 'Cuenta']) {
    testWidgets('$pestana cumple las guías', (tester) async {
      final semantica = tester.ensureSemantics();
      await _montar(tester);
      await _irA(tester, pestana);
      await _cumpleGuias(tester);
      semantica.dispose();
    });
  }
  for (final brillo in Brightness.values) {
    testWidgets('Ficha cumple las guías (${brillo.name})', (tester) async {
      final semantica = tester.ensureSemantics();
      final ofertas = [
        Oferta('Amazon', 49900, 'MXN', DateTime(2026, 11, 28)),
        Oferta('Mercado Libre', 45000, 'MXN', DateTime(2026, 11, 28)),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: crearTemaApp(brightness: brillo),
          home: DetalleOfertaPage(
            oferta: ofertas.first,
            ofertas: ofertas,
            onReportar: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _cumpleGuias(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('detalle-reportar')),
        200,
      );
      await tester.pumpAndSettle();
      await _cumpleGuias(tester);
      semantica.dispose();
    });

    testWidgets('Reportes con un reporte cumple las guías (${brillo.name})', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      final controller = ReportesController(
        repositorio: RepositorioReportesFalso(
          iniciales: const [
            Reporte(
              id: 'r1',
              uid: 'u1',
              producto: 'Audífonos',
              tienda: 'Amazon',
              precioCentavos: 45000,
              descripcion: 'Precio en caja',
              zona: 'Centro',
              creado: '2026-12-05T10:00:00.000Z',
            ),
          ],
        ),
        fotos: AlmacenFotosFalso(),
        uid: 'u1',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: crearTemaApp(brightness: brillo),
          home: ReportesPage(
            controller: controller,
            usuario: const UsuarioSesion(
              id: 'u1',
              correo: 'jose@utez.edu.mx',
              nombre: 'José',
              correoVerificado: true,
            ),
            foto: FotoFalsa(),
            ubicacion: UbicacionFalsa(),
            biometria: BiometriaFalsa(hayBiometria: false),
            compartir: CompartirFalso(),
            contacto: ContactoFalso(),
            qr: QrFalso(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _cumpleGuias(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('acciones-r1')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await _cumpleGuias(tester);
      semantica.dispose();
    });

    testWidgets('Ajustes cumple las guías (${brillo.name})', (tester) async {
      final semantica = tester.ensureSemantics();
      final controller = AjustesController(
        notificaciones: NotificacionesFalsas(),
        permisos: PermisosFalsos(
          estado: EstadoPermisoNotificaciones.denegado,
          alSolicitar: EstadoPermisoNotificaciones.concedido,
        ),
        preferencias: PreferenciasFalsas(activo: false),
      );
      await controller.cargar();
      await tester.pumpWidget(
        MaterialApp(
          theme: crearTemaApp(brightness: brillo),
          home: AjustesPage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      await _cumpleGuias(tester);
      semantica.dispose();
    });
  }
}

void _esBoton(WidgetTester tester, Finder dentro) {
  expect(
    tester.getSemantics(dentro),
    isSemantics(isButton: true, hasTapAction: true),
  );
}
