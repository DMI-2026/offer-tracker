// Capacidades del diseño de la web: O7 (WhatsApp), O10 (compartir), P3
// (recordatorio local y avisos push) y búsqueda por voz. Solo dobles: nada
// sale a la red ni abre apps reales.

import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:cazaofertas/busqueda/servicio_voz.dart';
import 'package:cazaofertas/capacidades/servicio_contacto.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:cazaofertas/web/ajustes.dart';
import 'package:cazaofertas/web/app.dart';
import 'package:cazaofertas/web/datos.dart';
import 'package:cazaofertas/web/ficha.dart';
import 'package:cazaofertas/web/servicios.dart';
import 'package:cazaofertas/web/sesion.dart';
import 'package:cazaofertas/web/ui.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ajustes/ayudas_falsas.dart';
import 'capacidades/fakes_capacidades.dart';
import 'notificaciones/fakes_avisos.dart';

const _usuario = UsuarioSesion(
  id: 'uid-42',
  correo: 'ana@utez.edu.mx',
  nombre: 'Ana',
  correoVerificado: true,
);

class _Banco {
  _Banco({
    EstadoPermisoNotificaciones permiso = EstadoPermisoNotificaciones.denegado,
    EstadoPermisoNotificaciones alSolicitar =
        EstadoPermisoNotificaciones.concedido,
    ServicioVoz? voz,
  })  : permisos = PermisosFalsos(estado: permiso, alSolicitar: alSolicitar),
        servicios = null {
    servicios = ServiciosWeb(
      compartir: compartir,
      contacto: contacto,
      notificaciones: notificaciones,
      permisos: permisos,
      preferencias: preferencias,
      voz: voz ?? ServicioVozFalso(),
      abrirEnlace: (url) async {
        enlaces.add(url);
        return abreEnlaces;
      },
    );
  }

  final compartir = CompartirFalso();
  final contacto = ContactoFalso();
  final enlaces = <Uri>[];
  bool abreEnlaces = true;
  final notificaciones = NotificacionesFalsas();
  final preferencias = PreferenciasFalsas();
  final PermisosFalsos permisos;
  ServiciosWeb? servicios;
}

Future<void> _abrir(
  WidgetTester tester,
  _Banco banco, {
  bool conSesion = false,
  AvisosDePrueba? avisos,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final db = FakeFirebaseFirestore();
  await tester.pumpWidget(
    CazaApp(
      authRepository: AuthRepositorioMemoria(
        inicial: conSesion ? _usuario : null,
      ),
      repositorioFavoritos: FirestoreFavoritosRepository(firestore: db),
      repositorioAlertas: FirestoreAlertasRepository(firestore: db),
      avisos: avisos?.servicio,
      servicios: banco.servicios,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _abrirFicha(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(TarjetaProducto).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
  await tester.pumpAndSettle();
  expect(find.byType(FichaPantalla), findsOneWidget);
}

Future<void> _irACuenta(WidgetTester tester) async {
  await tester.tap(find.text('Cuenta').last);
  await tester.pumpAndSettle();
}

Finder get _interruptorRecordatorio => find.descendant(
      of: find.ancestor(
        of: find.text('Recordatorio diario'),
        matching: find.byType(Row),
      ),
      matching: find.byType(Interruptor),
    );

void main() {
  group('O7 · servicio de contacto con wa.me', () {
    test('un número a 10 dígitos genera wa.me/52… con el texto de la oferta',
        () async {
      final urls = <Uri>[];
      final servicio = ServicioContactoSistema(
        lanzar: (url, {mode = LaunchMode.platformDefault}) async {
          urls.add(url);
          return true;
        },
      );
      const producto = Producto(
        id: 'p1',
        nombre: 'Audífonos Pro',
        categoria: 'Audio',
        marca: 'Zeta',
        desc: 'd',
        img: '',
        ofertas: [Oferta(t: 'amazon', precio: 129900)],
        enlace: 'https://tienda.example/audifonos',
      );
      final texto = textoOferta(producto);

      expect(servicio.esTelefonoValido('55 1234 5678'), isTrue);
      expect(
          await servicio.enviarMensaje(
              telefono: '55 1234 5678', mensaje: texto),
          isTrue);
      expect(urls.single.host, 'wa.me');
      expect(urls.single.path, '/525512345678');
      expect(urls.single.queryParameters['text'], texto);
      expect(texto, contains('Audífonos Pro'));
      expect(texto, contains('https://tienda.example/audifonos'));
    });

    test('un número inválido no abre nada', () async {
      final urls = <Uri>[];
      final servicio = ServicioContactoSistema(
        lanzar: (url, {mode = LaunchMode.platformDefault}) async {
          urls.add(url);
          return true;
        },
      );
      expect(servicio.esTelefonoValido('12345'), isFalse);
      expect(servicio.esTelefonoValido(''), isFalse);
      expect(await servicio.enviarMensaje(telefono: '12345', mensaje: 'hola'),
          isFalse);
      expect(urls, isEmpty);
    });
  });

  group('Ficha: botón «Ir»', () {
    testWidgets('abre el enlace https de la oferta fuera de la app',
        (tester) async {
      final banco = _Banco();
      await _abrir(tester, banco);
      await _abrirFicha(tester);

      await tester.tap(find.text('Ir').first);
      await tester.pumpAndSettle();

      expect(banco.enlaces, hasLength(1));
      expect(banco.enlaces.single.scheme, 'https');
      expect(banco.enlaces.single.host, isNotEmpty);
    });

    testWidgets('si no se puede abrir lo dice en vez de no hacer nada',
        (tester) async {
      final banco = _Banco()..abreEnlaces = false;
      await _abrir(tester, banco);
      await _abrirFicha(tester);

      await tester.tap(find.text('Ir').first);
      await tester.pumpAndSettle();

      expect(find.text('No pudimos abrir el enlace. Inténtalo de nuevo.'),
          findsWidgets);
    });
  });

  group('Ficha: WhatsApp y Compartir', () {
    testWidgets('número inválido muestra el error y no abre WhatsApp',
        (tester) async {
      final banco = _Banco();
      await _abrir(tester, banco);
      await _abrirFicha(tester);

      await tester.tap(find.text('Enviar por WhatsApp'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('whatsapp-telefono')), '123');
      await tester.tap(find.text('Abrir WhatsApp'));
      await tester.pumpAndSettle();

      expect(
          find.text('Escribe un número válido de 10 dígitos.'), findsWidgets);
      expect(banco.contacto.urls, isEmpty);
    });

    testWidgets('número válido abre wa.me con el texto de la oferta',
        (tester) async {
      final banco = _Banco();
      await _abrir(tester, banco, conSesion: true);
      await _abrirFicha(tester);

      await tester.tap(find.text('Enviar por WhatsApp'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('whatsapp-telefono')),
        '5512345678',
      );
      await tester.tap(find.text('Abrir WhatsApp'));
      await tester.pumpAndSettle();

      final url = banco.contacto.urls.single;
      expect(url.host, 'wa.me');
      expect(url.queryParameters['text'], contains('\$'));
      expect(url.toString(), isNot(contains('utez.edu.mx')));
    });

    testWidgets(
        'Compartir usa la hoja del sistema con texto sin datos '
        'personales', (tester) async {
      final banco = _Banco();
      await _abrir(tester, banco, conSesion: true);
      await _abrirFicha(tester);

      await tester.tap(find.text('Compartir'));
      await tester.pumpAndSettle();

      final texto = banco.compartir.ultimoTexto!;
      expect(texto, contains('\$'));
      expect(texto, contains('http'));
      expect(texto, isNot(contains('ana@utez.edu.mx')));
      expect(texto, isNot(contains('Ana')));
      expect(texto, isNot(contains('uid-42')));
    });
  });

  group('P3 · recordatorio diario en Ajustes', () {
    testWidgets(
        'activar explica, pide el permiso y programa a las 9:00; '
        'apagar cancela', (tester) async {
      final banco = _Banco();
      await _abrir(tester, banco, conSesion: true);
      await _irACuenta(tester);

      await tester.ensureVisible(_interruptorRecordatorio);
      await tester.tap(_interruptorRecordatorio);
      await tester.pumpAndSettle();
      expect(find.text('Activar notificaciones'), findsOneWidget);
      expect(find.text(textoPropositoRecordatorio), findsOneWidget);

      await tester.tap(find.text('Permitir'));
      await tester.pumpAndSettle();

      expect(banco.permisos.solicitudes, 1);
      expect(banco.notificaciones.diariosProgramados, 1);
      expect(banco.notificaciones.horaDiaria, 9);
      expect(banco.notificaciones.minutoDiario, 0);
      expect(banco.preferencias.activo, isTrue);

      await tester.pump(const Duration(seconds: 5));
      await tester.ensureVisible(_interruptorRecordatorio);
      await tester.tap(_interruptorRecordatorio);
      await tester.pumpAndSettle();

      expect(banco.notificaciones.cancelados, greaterThanOrEqualTo(1));
      expect(banco.preferencias.activo, isFalse);
    });

    testWidgets('denegado: explica y ofrece seguir sin recordatorio',
        (tester) async {
      final banco = _Banco(
        alSolicitar: EstadoPermisoNotificaciones.denegado,
      );
      await _abrir(tester, banco, conSesion: true);
      await _irACuenta(tester);

      await tester.ensureVisible(_interruptorRecordatorio);
      await tester.tap(_interruptorRecordatorio);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Permitir'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sin el permiso no podemos enviarte'),
          findsOneWidget);
      expect(banco.notificaciones.diariosProgramados, 0);
      expect(banco.preferencias.activo, isFalse);
    });

    testWidgets('denegado para siempre al pedir: lleva a Ajustes del sistema',
        (tester) async {
      final banco = _Banco(
        alSolicitar: EstadoPermisoNotificaciones.denegadoPermanentemente,
      );
      await _abrir(tester, banco, conSesion: true);
      await _irACuenta(tester);

      await tester.ensureVisible(_interruptorRecordatorio);
      await tester.tap(_interruptorRecordatorio);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Permitir'));
      await tester.pumpAndSettle();

      expect(find.text('Permiso bloqueado'), findsOneWidget);
      await tester.tap(find.text('Abrir ajustes'));
      await tester.pumpAndSettle();

      expect(banco.permisos.ajustesAbiertos, 1);
      expect(banco.notificaciones.diariosProgramados, 0);
    });

    testWidgets('ya bloqueado en el sistema: explica y abre Ajustes',
        (tester) async {
      final banco = _Banco(
        permiso: EstadoPermisoNotificaciones.denegadoPermanentemente,
      );
      await _abrir(tester, banco, conSesion: true);
      await _irACuenta(tester);

      await tester.ensureVisible(_interruptorRecordatorio);
      await tester.tap(_interruptorRecordatorio);
      await tester.pumpAndSettle();

      expect(find.text('Notificaciones bloqueadas'), findsOneWidget);
      expect(find.textContaining('seguir buscando precios'), findsOneWidget);
      await tester.tap(find.text('Abrir ajustes'));
      await tester.pumpAndSettle();

      expect(banco.permisos.ajustesAbiertos, 1);
      expect(banco.permisos.solicitudes, 0);
    });
  });

  group('P3 · avisos push (FCM) en Cuenta', () {
    testWidgets('apagarlos borra el token de la cuenta y del teléfono',
        (tester) async {
      final avisos = AvisosDePrueba();
      final banco = _Banco();
      await _abrir(tester, banco, conSesion: true, avisos: avisos);
      await _irACuenta(tester);

      expect(avisos.registro.dispositivos.containsKey('uid-42'), isTrue);
      expect(avisos.servicio.activos, isTrue);

      final interruptor = find.byType(Interruptor).first;
      await tester.ensureVisible(interruptor);
      await tester.tap(interruptor);
      await tester.pumpAndSettle();

      expect(avisos.servicio.activos, isFalse);
      expect(avisos.registro.dispositivos, isEmpty);
      expect(avisos.mensajeria.tokensBorrados, 1);
      expect(avisos.preferencias.desactivados, isTrue);
    });
  });

  group('Búsqueda por voz', () {
    testWidgets('explica el micrófono y escribe lo dictado en el buscador',
        (tester) async {
      final voz = ServicioVozFalso(resultado: 'audífonos');
      await _abrir(tester, _Banco(voz: voz));

      await tester.tap(find.byKey(const Key('buscar-voz')));
      await tester.pumpAndSettle();
      expect(find.text('Buscar por voz'), findsOneWidget);
      expect(find.text(textoPropositoVoz), findsOneWidget);
      expect(voz.llamadas, 0);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(voz.llamadas, 1);
      expect(find.widgetWithText(TextField, 'audífonos'), findsOneWidget);
    });

    testWidgets('si no acepta la explicación no se escucha nada',
        (tester) async {
      final voz = ServicioVozFalso();
      await _abrir(tester, _Banco(voz: voz));

      await tester.tap(find.byKey(const Key('buscar-voz')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();

      expect(voz.llamadas, 0);
    });

    testWidgets('sin servicio o permiso avisa y deja escribir', (tester) async {
      final voz = ServicioVozFalso(hayServicio: false);
      await _abrir(tester, _Banco(voz: voz));

      await tester.tap(find.byKey(const Key('buscar-voz')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(
          find.textContaining('Puedes escribir el producto'), findsOneWidget);
      expect(voz.llamadas, 0);
    });
  });
}
