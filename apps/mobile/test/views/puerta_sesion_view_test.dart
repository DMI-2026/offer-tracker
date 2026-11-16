import 'dart:async';
import 'package:cazaofertas/models/usuario.dart';
import 'package:cazaofertas/repositories/auth_repository.dart';
import 'package:cazaofertas/viewmodels/auth_view_model.dart';
import 'package:cazaofertas/views/login_view.dart';
import 'package:cazaofertas/views/puerta_sesion_view.dart';
import 'package:cazaofertas/views/registro_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<Usuario?>.broadcast();

  @override
  Stream<Usuario?> get sesion => _controller.stream;

  @override
  Future<Usuario?> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async =>
      Usuario(id: 'u1', correo: correo, nombre: 'Test');

  @override
  Future<Usuario?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async =>
      Usuario(id: 'u1', correo: correo, nombre: nombre);

  @override
  Future<void> cerrarSesion() async {}
}

void main() {
  testWidgets('PuertaSesionView alterna entre Login y Registro, y muestra child con sesión',
      (tester) async {
    final repo = FakeAuthRepository();
    final vm = AuthViewModel(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: PuertaSesionView(
          viewModel: vm,
          child: const Scaffold(body: Text('Contenido Principal')),
        ),
      ),
    );

    // Sin usuario, empieza en Login
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(RegistroView), findsNothing);
    expect(find.text('Contenido Principal'), findsNothing);

    // Tocar 'Crear una cuenta' cambia a RegistroView
    await tester.tap(find.text('Crear una cuenta'));
    await tester.pump();

    expect(find.byType(RegistroView), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);

    // Tocar 'Ya tengo cuenta' regresa a LoginView
    await tester.tap(find.text('Ya tengo cuenta'));
    await tester.pump();

    expect(find.byType(LoginView), findsOneWidget);

    // Al autenticar, muestra el contenido principal
    await vm.iniciarSesion(
      correo: 'ana@utez.edu.mx',
      contrasena: 'password123',
    );
    await tester.pump();

    expect(find.text('Contenido Principal'), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);
    expect(find.byType(RegistroView), findsNothing);
  });
}
