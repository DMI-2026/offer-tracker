import 'dart:async';

import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/sesion/auth_repository.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:cazaofertas/web/app.dart';
import 'package:cazaofertas/web/ficha.dart';
import 'package:cazaofertas/web/sesion.dart';
import 'package:cazaofertas/web/ui.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AuthVerificableFake implements AuthRepository {
  _AuthVerificableFake(this._actual);

  UsuarioSesion? _actual;
  final _ctrl = StreamController<UsuarioSesion?>.broadcast();

  @override
  Stream<UsuarioSesion?> get sesion async* {
    yield _actual;
    yield* _ctrl.stream;
  }

  @override
  Future<UsuarioSesion?> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async =>
      _actual;

  @override
  Future<UsuarioSesion?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async =>
      _actual;

  @override
  Future<void> recuperarContrasena({required String correo}) async {}

  @override
  Future<void> reenviarVerificacion() async {}

  @override
  Future<bool> comprobarVerificacion() async {
    if (_actual == null) return false;
    _actual = _actual!.conCorreoVerificado(true);
    _ctrl.add(_actual);
    return true;
  }

  @override
  Future<void> cerrarSesion() async {
    _actual = null;
    _ctrl.add(null);
  }
}

void main() {
  testWidgets('el port abre, busca y navega sin sesión', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const CazaApp());
    await tester.pumpAndSettle();

    expect(find.text('Cazaofertas'), findsOneWidget);
    expect(find.text('OFERTAS'), findsOneWidget);
    expect(find.byType(SliverGrid), findsAny);
    expect(find.byType(TarjetaProducto), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'audifonos');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TarjetaProducto).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(FichaPantalla), findsOneWidget);
    expect(find.text('Precio objetivo'), findsWidgets);
    await tester.tap(
      find.descendant(
        of: find.byType(FichaPantalla),
        matching: find.byIcon(Icons.close_rounded),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardados').last);
    await tester.pumpAndSettle();
    expect(find.text('FAVORITOS'), findsOneWidget);

    // Cuenta exige sesión: sin ella se abre el acceso de una vez.
    await tester.tap(find.text('Cuenta').last);
    await tester.pumpAndSettle();
    expect(find.text('Buenas decisiones\nempiezan aquí.'), findsOneWidget);
  });

  testWidgets('sin sesión, tocar Guardar producto pide iniciar sesión', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(
      CazaApp(
        authRepository: AuthRepositorioMemoria(),
        repositorioFavoritos: FirestoreFavoritosRepository(firestore: db),
        repositorioAlertas: FirestoreAlertasRepository(firestore: db),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TarjetaProducto).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
    await tester.pumpAndSettle();

    final btnGuardar = find.text('Guardar producto');
    await tester.ensureVisible(btnGuardar);
    await tester.tap(btnGuardar);
    await tester.pumpAndSettle();

    expect(
      find.text('Inicia sesión para guardar productos en tu cuenta.'),
      findsOneWidget,
    );
    final docs = await db.collection('favoritos').get();
    expect(docs.docs, isEmpty);
  });

  testWidgets(
    'guardados y alertas se sincronizan en Cloud Firestore con ranuras C-21 y confirmación H-04',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = FakeFirebaseFirestore();
      await db.collection('favoritos').doc('fav-remoto').set({
        'uid': 'uid-42',
        'producto': 'Teclado Mecánico RGB',
        'tienda': 'Amazon',
        'precio_centavos': 89900,
        'moneda': 'MXN',
        'creado': '2026-12-08T10:00:00.000Z',
      });

      final auth = AuthRepositorioMemoria(
        inicial: const UsuarioSesion(
          id: 'uid-42',
          correo: 'ana@utez.edu.mx',
          nombre: 'Ana',
          correoVerificado: true,
        ),
      );

      await tester.pumpWidget(
        CazaApp(
          authRepository: auth,
          repositorioFavoritos: FirestoreFavoritosRepository(firestore: db),
          repositorioAlertas: FirestoreAlertasRepository(firestore: db),
        ),
      );
      await tester.pumpAndSettle();

      // Favorito creado en otro dispositivo aparece en Guardados (H-04).
      await tester.tap(find.text('Guardados').last);
      await tester.pumpAndSettle();
      expect(find.text('Teclado Mecánico RGB'), findsOneWidget);

      // Volver a Buscar, abrir una ficha, guardar favorito y crear alerta.
      await tester.tap(find.text('Buscar').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(TarjetaProducto).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
      await tester.pumpAndSettle();

      final btnGuardar = find.text('Guardar producto');
      await tester.ensureVisible(btnGuardar);
      await tester.tap(btnGuardar);
      await tester.pumpAndSettle();

      final favsTrasGuardar = await db.collection('favoritos').get();
      expect(favsTrasGuardar.docs.length, 2);

      final campoObjetivo = find.descendant(
        of: find.byType(FichaPantalla),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(campoObjetivo);
      await tester.enterText(campoObjetivo, '550');
      await tester.tap(find.text('Avisarme'));
      await tester.pumpAndSettle();

      // Verifica ranura {uid}_0 en Firestore (C-21).
      final docAlerta = await db.collection('alertas').doc('uid-42_0').get();
      expect(docAlerta.exists, isTrue);
      expect(docAlerta.data()!['uid'], 'uid-42');
      expect(docAlerta.data()!['objetivo_centavos'], 55000);
      expect(docAlerta.data()!['activa'], isTrue);

      // Deja que el SnackBar desaparezca, sube al botón cerrar e ir a Alertas.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final cerrarFicha = find.descendant(
        of: find.byType(FichaPantalla),
        matching: find.byIcon(Icons.close_rounded),
      );
      await tester.ensureVisible(cerrarFicha);
      await tester.pumpAndSettle();
      await tester.tap(cerrarFicha);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alertas').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Precio objetivo'), findsOneWidget);

      await tester.tap(find.byType(Interruptor).first);
      await tester.pumpAndSettle();
      final pausada = await db.collection('alertas').doc('uid-42_0').get();
      expect(pausada.data()!['activa'], isFalse);

      await tester.tap(find.byTooltip('Borrar alerta'));
      await tester.pumpAndSettle();
      final borrada = await db.collection('alertas').doc('uid-42_0').get();
      expect(borrada.exists, isFalse);

      // Quitar un guardado desde la lista pide confirmación (H-04).
      await tester.tap(find.text('Guardados').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Quitar de favoritos').first);
      await tester.pumpAndSettle();
      expect(find.text('Quitar de guardados'), findsOneWidget);
      await tester.tap(find.text('Quitar'));
      await tester.pumpAndSettle();

      final favsFinales = await db.collection('favoritos').get();
      expect(favsFinales.docs.length, 1);
    },
  );

  testWidgets(
    'correo sin verificar bloquea crear alertas hasta pulsar Ya lo verifiqué',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = FakeFirebaseFirestore();
      final auth = _AuthVerificableFake(
        const UsuarioSesion(
          id: 'uid-99',
          correo: 'luis@utez.edu.mx',
          nombre: 'Luis',
          correoVerificado: false,
        ),
      );

      await tester.pumpWidget(
        CazaApp(
          authRepository: auth,
          repositorioFavoritos: FirestoreFavoritosRepository(firestore: db),
          repositorioAlertas: FirestoreAlertasRepository(firestore: db),
        ),
      );
      await tester.pumpAndSettle();

      // Intenta crear alerta sin verificar correo.
      await tester.ensureVisible(find.byType(TarjetaProducto).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
      await tester.pumpAndSettle();

      final campoObjetivo = find.descendant(
        of: find.byType(FichaPantalla),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(campoObjetivo);
      await tester.enterText(campoObjetivo, '300');
      await tester.tap(find.text('Avisarme'));
      await tester.pumpAndSettle();

      expect((await db.collection('alertas').get()).docs, isEmpty);

      // Cierra ficha, confirma verificación en Alertas y vuelve a crearla.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final cerrarFicha = find.descendant(
        of: find.byType(FichaPantalla),
        matching: find.byIcon(Icons.close_rounded),
      );
      await tester.ensureVisible(cerrarFicha);
      await tester.pumpAndSettle();
      await tester.tap(cerrarFicha);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alertas').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Verifica tu correo para crear o editar alertas'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ya lo verifiqué'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buscar').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(TarjetaProducto).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
      await tester.pumpAndSettle();

      await tester.ensureVisible(campoObjetivo);
      await tester.enterText(campoObjetivo, '300');
      await tester.tap(find.text('Avisarme'));
      await tester.pumpAndSettle();

      final doc = await db.collection('alertas').doc('uid-99_0').get();
      expect(doc.exists, isTrue);
    },
  );
}
