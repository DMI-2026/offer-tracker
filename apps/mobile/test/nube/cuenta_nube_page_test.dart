import 'package:cazaofertas/nube/cuenta_nube_page.dart';
import 'package:cazaofertas/nube/oferta_nube.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayudas/fakes_firebase.dart';

/// #108: el catálogo compartido (`ofertas`) solo lo escriben las cuentas de
/// `editores/{uid}`; a los demás no se les muestra un formulario que siempre
/// falla ni una lista que no pueden cambiar.
void main() {
  const usuario = UsuarioSesion(
    id: 'uid-1',
    correo: 'usuario@example.com',
    nombre: 'Usuario',
    correoVerificado: true,
  );

  Future<OfertasNubeFake> montar(
    WidgetTester tester, {
    required bool editor,
  }) async {
    final repositorio = OfertasNubeFake(
      editores: editor ? {'uid-1'} : const {},
      iniciales: const [
        OfertaNube(
          id: 'o1',
          producto: 'Café de grano',
          tienda: 'Soriana',
          precioCentavos: 15900,
          moneda: 'MXN',
          activa: true,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CuentaNubePage(
          usuario: usuario,
          repositorio: repositorio,
          onCerrarSesion: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repositorio;
  }

  testWidgets('una cuenta normal no ve el formulario ni el catálogo',
      (tester) async {
    final repositorio = await montar(tester, editor: false);

    expect(find.text('Oferta en Firestore'), findsNothing);
    expect(find.text('Guardar oferta en la nube'), findsNothing);
    expect(find.text('Ofertas compartidas'), findsNothing);
    expect(find.text('Café de grano'), findsNothing);
    expect(find.textContaining('reglas'), findsNothing);
    // Tampoco se lee el catálogo si no se va a mostrar.
    expect(repositorio.lecturas, 0);
    // Lo demás de la cuenta sigue ahí.
    expect(find.text('usuario@example.com'), findsOneWidget);
    expect(find.text('Abrir ajustes y notificaciones'), findsOneWidget);
  });

  testWidgets('un editor ve el catálogo y agrega ofertas con textos de usuario',
      (tester) async {
    final repositorio = await montar(tester, editor: true);

    expect(find.text('Catálogo de ofertas'), findsOneWidget);
    expect(find.text('Café de grano'), findsOneWidget);
    expect(find.textContaining('Firestore'), findsNothing);
    expect(find.textContaining('reglas'), findsNothing);

    await tester.enterText(find.byKey(const Key('nube-producto')), 'Té verde');
    await tester.enterText(find.byKey(const Key('nube-tienda')), 'Walmart');
    await tester.enterText(find.byKey(const Key('nube-precio')), '89.90');
    await tester.ensureVisible(find.byKey(const Key('nube-guardar')));
    await tester.tap(find.byKey(const Key('nube-guardar')));
    await tester.pumpAndSettle();

    expect(repositorio.ofertas.map((o) => o.producto), contains('Té verde'));
    expect(find.text('Oferta agregada al catálogo.'), findsOneWidget);
    expect(find.textContaining('Firestore'), findsNothing);
  });
}
