import 'dart:async';

import 'package:cazaofertas/web/mis_reportes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../capacidades/fakes_capacidades.dart';
import 'entorno_reportes.dart';

/// Botón de la tarjeta de un reporte (no el del diálogo).
Finder _enTarjeta(String texto) => find.descendant(
      of: find.byKey(const Key('reporte-${uidPrueba}_0')),
      matching: find.text(texto),
    );

Future<void> _tocarEnTarjeta(WidgetTester tester, String texto) async {
  await tester.ensureVisible(_enTarjeta(texto));
  await tester.pumpAndSettle();
  await tester.tap(_enTarjeta(texto));
  await tester.pumpAndSettle();
}

Future<void> _confirmarBorrado(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Borrar'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('F2 «Mis reportes»: estados de la lista', () {
    testWidgets('sin reportes muestra el estado vacío', (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await irAMisReportes(tester);

      expect(find.text('MIS REPORTES'), findsOneWidget);
      expect(
        find.text(
          'Aún no reportas precios. Se hace desde la ficha de un producto.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('mientras carga muestra el indicador de progreso',
        (tester) async {
      final entorno = EntornoReportes();
      final espera = Completer<void>();
      entorno.repositorio.esperaListar = espera;
      await montarApp(tester, entorno);
      await entorno.sembrar();

      await tester.tap(find.text('Cuenta').last);
      await tester.pumpAndSettle();
      final abrir = find.widgetWithText(TextButton, 'Abrir');
      await tester.ensureVisible(abrir);
      await tester.pumpAndSettle();
      await tester.tap(abrir);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Audífonos Bluetooth'), findsNothing);

      espera.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Audífonos Bluetooth'), findsOneWidget);
    });

    testWidgets('si falla la lectura muestra el error y permite reintentar',
        (tester) async {
      final entorno = EntornoReportes();
      entorno.repositorio.errorAlListar = Exception('sin red');
      await montarApp(tester, entorno);
      await entorno.sembrar();
      await irAMisReportes(tester);

      expect(
        find.text('No se pudo cargar el reporte. Inténtalo de nuevo.'),
        findsOneWidget,
      );

      entorno.repositorio.errorAlListar = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.text('Audífonos Bluetooth'), findsOneWidget);
    });

    testWidgets('lista los reportes del usuario y «Ver foto» solo con foto',
        (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await entorno.sembrar(conFoto: true);
      await entorno.sembrar(
        id: '${uidPrueba}_1',
        producto: 'Teclado Mecánico',
        tienda: 'Walmart',
        centavos: 89900,
      );
      // Un reporte de otra cuenta nunca aparece.
      await entorno.db.collection('reportes').doc('otro_0').set({
        'uid': 'otro',
        'producto': 'Ajeno',
        'tienda': 'Tienda',
        'precio_centavos': 100,
        'descripcion': '',
        'zona': 'Centro',
        'creado': '2026-12-08T10:00:00.000Z',
      });
      await irAMisReportes(tester);

      expect(find.text('Audífonos Bluetooth'), findsOneWidget);
      expect(find.text('Teclado Mecánico'), findsOneWidget);
      expect(find.text('Ajeno'), findsNothing);
      expect(find.text('Ver foto'), findsOneWidget);

      await _tocarEnTarjeta(tester, 'Ver foto');
      expect(find.byKey(const Key('foto-reporte')), findsOneWidget);
      expect(entorno.fotos.bytes, isNotEmpty);
    });
  });

  group('F2 editar', () {
    testWidgets('cambia precio, tienda y descripción tras la biometría',
        (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await entorno.sembrar();
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Editar');
      final campos = find.byType(TextField);
      await tester.enterText(campos.at(0), '399.50');
      await tester.enterText(campos.at(1), 'Liverpool');
      await tester.enterText(campos.at(2), 'Con descuento');
      await tocarTexto(tester, 'Guardar cambios');

      final datos =
          (await entorno.db.collection('reportes').doc('${uidPrueba}_0').get())
              .data()!;
      expect(datos['precio_centavos'], 39950);
      expect(datos['tienda'], 'Liverpool');
      expect(datos['descripcion'], 'Con descuento');
      expect(entorno.biometria.llamadas, 1);
      expect(find.text('Reporte actualizado.'), findsWidgets);
    });

    testWidgets('con la biometría denegada no cambia nada', (tester) async {
      final entorno = EntornoReportes(
        biometria: BiometriaFalsa(resultado: false),
      );
      await montarApp(tester, entorno);
      await entorno.sembrar();
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Editar');
      await tester.enterText(find.byType(TextField).at(1), 'Liverpool');
      await tocarTexto(tester, 'Guardar cambios');

      final datos =
          (await entorno.db.collection('reportes').doc('${uidPrueba}_0').get())
              .data()!;
      expect(datos['tienda'], 'Amazon');
      expect(find.text('La confirmación biométrica no se completó.'),
          findsWidgets);
    });

    testWidgets('puede cambiar la foto: sube la nueva y marca con_foto',
        (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await entorno.sembrar();
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Editar');
      expect(find.text('Este reporte no tiene foto.'), findsOneWidget);
      await tocarTexto(tester, 'Galería');
      expect(
          find.text('Foto nueva lista: se sube al guardar.'), findsOneWidget);
      await tocarTexto(tester, 'Guardar cambios');

      final reporte =
          await entorno.db.collection('reportes').doc('${uidPrueba}_0').get();
      expect(reporte.data()!['con_foto'], isTrue);
      final foto =
          await entorno.db.collection('fotos').doc('${uidPrueba}_0').get();
      expect(foto.data()!.keys.toSet(), {'uid', 'datos', 'tipo', 'creado'});
      expect(find.text('Ver foto'), findsOneWidget);
    });

    testWidgets('puede quitar la foto: con_foto false y se borra fotos/{id}',
        (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await entorno.sembrar(conFoto: true);
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Editar');
      await tocarTexto(tester, 'Quitar foto');
      expect(find.text('La foto se quitará al guardar.'), findsOneWidget);
      await tocarTexto(tester, 'Guardar cambios');

      final reporte =
          await entorno.db.collection('reportes').doc('${uidPrueba}_0').get();
      expect(reporte.data()!['con_foto'], isFalse);
      expect(
        (await entorno.db.collection('fotos').doc('${uidPrueba}_0').get())
            .exists,
        isFalse,
      );
      expect(find.text('Ver foto'), findsNothing);
    });
  });

  group('F2 borrar', () {
    testWidgets('borra primero la foto y luego el reporte', (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await entorno.sembrar(conFoto: true);
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Borrar');
      expect(find.text('¿Borrar reporte?'), findsOneWidget);
      await _confirmarBorrado(tester);

      expect(entorno.eventos, ['borrar-foto', 'borrar-reporte']);
      expect(entorno.biometria.llamadas, 1);
      expect((await entorno.db.collection('reportes').get()).docs, isEmpty);
      expect((await entorno.db.collection('fotos').get()).docs, isEmpty);
      expect(find.text('Reporte borrado.'), findsWidgets);
      expect(
        find.text(
          'Aún no reportas precios. Se hace desde la ficha de un producto.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('con la biometría denegada no borra ni el reporte ni la foto',
        (tester) async {
      final entorno = EntornoReportes(
        biometria: BiometriaFalsa(resultado: false),
      );
      await montarApp(tester, entorno);
      await entorno.sembrar(conFoto: true);
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Borrar');
      await _confirmarBorrado(tester);

      expect(entorno.biometria.llamadas, 1);
      expect(entorno.eventos, isEmpty);
      expect(
          (await entorno.db.collection('reportes').get()).docs, hasLength(1));
      expect((await entorno.db.collection('fotos').get()).docs, hasLength(1));
    });

    testWidgets('cancelar el diálogo no pide biometría ni borra',
        (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await entorno.sembrar();
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Borrar');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(entorno.biometria.llamadas, 0);
      expect(entorno.eventos, isEmpty);
      expect(
          (await entorno.db.collection('reportes').get()).docs, hasLength(1));
    });

    testWidgets('si la foto no se puede borrar, el reporte se conserva',
        (tester) async {
      final entorno = EntornoReportes();
      await montarApp(tester, entorno);
      await entorno.sembrar(conFoto: true);
      await entorno.db.collection('fotos').doc('${uidPrueba}_0').delete();
      entorno.fotos.fallarBorrado = true;
      await irAMisReportes(tester);

      await _tocarEnTarjeta(tester, 'Borrar');
      await _confirmarBorrado(tester);

      expect(entorno.eventos, ['borrar-foto']);
      expect(
          (await entorno.db.collection('reportes').get()).docs, hasLength(1));
      expect(
        find.text('No se pudo borrar el reporte. Inténtalo de nuevo.'),
        findsWidgets,
      );
    });
  });

  testWidgets('abrirMisReportes sin sesión pide iniciar sesión',
      (tester) async {
    final entorno = EntornoReportes();
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(entorno.app(usuario: null));
    await tester.pumpAndSettle();
    final contexto = tester.element(find.byType(Scaffold).first);
    unawaited(abrirMisReportes(contexto));
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión para ver tus reportes.'), findsOneWidget);
  });
}
