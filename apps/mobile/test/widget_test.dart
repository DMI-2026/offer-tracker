import 'dart:async';

import 'package:cazaofertas/busqueda/repositorio_productos.dart';
import 'package:cazaofertas/diseno/preferencias_tema.dart';
import 'package:cazaofertas/main.dart';
import 'package:cazaofertas/onboarding/preferencias_onboarding.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas/fakes_firebase.dart';

class RepositorioPrueba implements RepositorioProductos {
  RepositorioPrueba(this.responder);
  final Future<List<Oferta>> Function(String) responder;
  @override
  Future<List<Oferta>> buscar(String consulta) => responder(consulta);
}

void main() {
  Future<void> montarYBuscar(
    WidgetTester tester,
    RepositorioPrueba repositorio,
  ) async {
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
        preferenciasTema: PreferenciasTemaMemoria(),
        preferenciasOnboarding: PreferenciasOnboardingMemoria(visto: true),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Buscar').last);
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets('la pantalla inicial presenta la propuesta y navegación', (
    tester,
  ) async {
    await tester.pumpWidget(
      CazaofertasApp(
        repositorio: RepositorioPrueba((_) async => []),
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
    expect(find.text('CAZAOFERTAS'), findsOneWidget);
    expect(find.text('Encuentra el precio\nque sí conviene.'), findsOneWidget);
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Alertas'), findsOneWidget);
  });

  testWidgets('al escribir muestra la consulta y sus ofertas', (tester) async {
    await montarYBuscar(
      tester,
      RepositorioPrueba((consulta) async {
        expect(consulta, 'audifonos');
        return [
          Oferta('Tienda A', 45025, 'MXN', DateTime(2026, 11, 11, 13, 30)),
        ];
      }),
    );
    await tester.enterText(find.byType(TextField), 'audifonos');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Ofertas para "audifonos"'), findsOneWidget);
    expect(find.text('Tienda A'), findsOneWidget);
    expect(find.text('450.25 MXN'), findsOneWidget);
    expect(find.text('Actualizado: 11/11/2026 13:30'), findsOneWidget);
  });

  testWidgets('informa cuando el catálogo no tiene coincidencias', (
    tester,
  ) async {
    await montarYBuscar(tester, RepositorioPrueba((_) async => []));
    await tester.enterText(find.byType(TextField), 'teclado');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Sin ofertas para este producto.'), findsOneWidget);
  });
  testWidgets('reintenta la misma consulta y se recupera de un fallo', (
    tester,
  ) async {
    final pendiente = Completer<List<Oferta>>();
    final consultas = <String>[];
    await montarYBuscar(
      tester,
      RepositorioPrueba((consulta) {
        consultas.add(consulta);
        if (consultas.length == 1) return pendiente.future;
        return Future.value([Oferta('Tienda B', 12300, 'MXN', DateTime(2026))]);
      }),
    );
    await tester.enterText(find.byType(TextField), 'audífonos');
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pendiente.completeError(Exception('Sin red'));
    await tester.pump();
    expect(find.textContaining('Revisa tu conexión'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(consultas, ['audífonos', 'audífonos']);
    expect(find.text('Tienda B'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
  });
}
