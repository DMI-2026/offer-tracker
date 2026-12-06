import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/diseno/tema_app.dart';
import 'package:cazaofertas/sesion/auth_failure.dart';
import 'package:cazaofertas/sesion/puerta_sesion.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayudas/fakes_firebase.dart';

class RepositorioProductosVacio implements RepositorioProductos {
  @override
  Future<List<Oferta>> buscar(String consulta) async => [];
}

void main() {
  testWidgets('registrarse desde el login lleva al inicio', (tester) async {
    final auth = AuthRepositoryFake();
    await tester.pumpWidget(
      MaterialApp(
        theme: crearTemaApp(),
        home: PuertaSesion(
          authRepository: auth,
          repositorioProductos: RepositorioProductosVacio(),
          repositorioOfertasNube: OfertasNubeFake(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Inicia sesión'), findsOneWidget);
    await tester.tap(find.text('Crear una cuenta'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(find.byKey(const Key('nombre')), 'José Eduardo');
    await tester.enterText(find.byKey(const Key('correo')), 'jose@utez.edu.mx');
    await tester.enterText(find.byKey(const Key('contrasena')), 'Offer2026!A');
    await tester.tap(find.text('Registrarme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('CAZAOFERTAS'), findsOneWidget);
    expect(auth.llamadasRegistro, 1);
    await auth.cerrar();
  });

  testWidgets('una sesión guardada entra directo al inicio', (tester) async {
    final auth = AuthRepositoryFake(
      inicial: const UsuarioSesion(
        id: 'uid-9',
        correo: 'vuelve@utez.edu.mx',
        nombre: 'Vuelve',
        correoVerificado: true,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: crearTemaApp(),
        home: PuertaSesion(
          authRepository: auth,
          repositorioProductos: RepositorioProductosVacio(),
          repositorioOfertasNube: OfertasNubeFake(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Inicia sesión'), findsNothing);
    expect(find.text('CAZAOFERTAS'), findsOneWidget);
    expect(find.text('Cuenta'), findsOneWidget);
    await auth.cerrar();
  });

  testWidgets('credenciales incorrectas se avisan sin salir del login', (
    tester,
  ) async {
    final auth = AuthRepositoryFake()
      ..errorSiguiente = const CredencialesInvalidas();
    await tester.pumpWidget(
      MaterialApp(
        theme: crearTemaApp(),
        home: PuertaSesion(
          authRepository: auth,
          repositorioProductos: RepositorioProductosVacio(),
          repositorioOfertasNube: OfertasNubeFake(),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byKey(const Key('correo')), 'jose@utez.edu.mx');
    await tester.enterText(find.byKey(const Key('contrasena')), 'incorrecta');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
    expect(find.text('Inicia sesión'), findsOneWidget);
    await auth.cerrar();
  });

  testWidgets('recuperar contraseña responde igual exista o no la cuenta', (
    tester,
  ) async {
    final auth = AuthRepositoryFake();
    await tester.pumpWidget(
      MaterialApp(
        theme: crearTemaApp(),
        home: PuertaSesion(
          authRepository: auth,
          repositorioProductos: RepositorioProductosVacio(),
          repositorioOfertasNube: OfertasNubeFake(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('recuperar-contrasena')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('recuperar-correo')),
      'nadie@utez.edu.mx',
    );
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(auth.llamadasRecuperacion, 1);
    expect(
      find.text(
        'Si el correo tiene una cuenta, te enviamos un enlace para '
        'restablecer la contraseña.',
      ),
      findsOneWidget,
    );
    await auth.cerrar();
  });
}
