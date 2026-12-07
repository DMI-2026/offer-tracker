import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:cazaofertas/notificaciones/servicio_avisos_push.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes_avisos.dart';

/// Avisos push de alertas (FCM) con dobles: sin red ni Firebase real.
void main() {
  test('con permiso concedido registra el token del teléfono al iniciar sesión',
      () async {
    final p = AvisosDePrueba();

    await p.servicio.iniciarSesion('uid-1');

    expect(p.registro.dispositivos['uid-1'], {
      'token': MensajeriaFalsa.tokenDePrueba,
      'plataforma': 'android',
      'actualizado': '2026-12-07T12:00:00.000Z',
    });
    expect(p.servicio.activos, isTrue);
    expect(p.mostrador.canalesPreparados, 1);
    // Nunca pide el permiso por su cuenta.
    expect(p.permisos.solicitudes, 0);
  });

  test('sin permiso no registra nada ni pide el permiso al arrancar', () async {
    final p = AvisosDePrueba(permiso: EstadoPermisoNotificaciones.denegado);

    await p.servicio.iniciarSesion('uid-1');

    expect(p.registro.dispositivos, isEmpty);
    expect(p.mensajeria.tokensPedidos, 0);
    expect(p.permisos.solicitudes, 0);
    expect(p.servicio.activos, isFalse);
    expect(p.servicio.debeOfrecer, isTrue);
  });

  test('si se apagaron en Ajustes, no se registra aunque haya permiso',
      () async {
    final p = AvisosDePrueba(desactivados: true);

    await p.servicio.iniciarSesion('uid-1');

    expect(p.registro.dispositivos, isEmpty);
    expect(p.servicio.debeOfrecer, isFalse);
  });

  test('activar después de conceder el permiso registra el token', () async {
    final p = AvisosDePrueba(permiso: EstadoPermisoNotificaciones.denegado);
    await p.servicio.iniciarSesion('uid-1');

    expect(await p.servicio.activar(), isFalse);
    p.permisos.estado = EstadoPermisoNotificaciones.concedido;
    expect(await p.servicio.activar(), isTrue);

    expect(p.registro.dispositivos.keys, ['uid-1']);
    expect(p.servicio.debeOfrecer, isFalse);
  });

  test('un token renovado reemplaza al anterior', () async {
    final p = AvisosDePrueba();
    await p.servicio.iniciarSesion('uid-1');

    p.mensajeria.renovados.add('token-renovado-0123456789abcdef');
    await pumpEventQueue();

    expect(p.registro.dispositivos['uid-1']!['token'],
        'token-renovado-0123456789abcdef');
  });

  test('un token fuera del rango de las reglas no se guarda', () async {
    final p = AvisosDePrueba();
    p.mensajeria.token = 'corto';

    await p.servicio.iniciarSesion('uid-1');

    expect(p.registro.dispositivos, isEmpty);
    expect(p.servicio.activos, isFalse);
  });

  test('en primer plano muestra el aviso con notificación local', () async {
    final p = AvisosDePrueba();
    await p.servicio.iniciarSesion('uid-1');

    p.mensajeria.primerPlano.add(const AvisoPush(
      titulo: 'Bajó de precio: monitor',
      cuerpo: r'Amazon: $2,499.00 (tu objetivo: $2,500.00)',
      alertaId: 'uid-1_0',
    ));
    await pumpEventQueue();

    expect(p.mostrador.mostrados, [
      (
        'Bajó de precio: monitor',
        r'Amazon: $2,499.00 (tu objetivo: $2,500.00)'
      ),
    ]);
  });

  test('con los avisos apagados no muestra mensajes en primer plano', () async {
    final p = AvisosDePrueba(desactivados: true);
    await p.servicio.iniciarSesion('uid-1');

    p.mensajeria.primerPlano.add(const AvisoPush(titulo: 'x', cuerpo: 'y'));
    await pumpEventQueue();

    expect(p.mostrador.mostrados, isEmpty);
  });

  test('tocar un aviso (o abrir la app con uno) pide abrir Alertas', () async {
    final p = AvisosDePrueba(inicial: const AvisoPush(alertaId: 'uid-1_0'));
    var aperturas = 0;
    p.servicio.abrirAlertas.listen((_) => aperturas++);

    await p.servicio.iniciarSesion('uid-1');
    await pumpEventQueue();
    expect(aperturas, 1);

    p.mensajeria.tocados.add(const AvisoPush(alertaId: 'uid-1_0'));
    await pumpEventQueue();
    expect(aperturas, 2);
  });

  test('desactivar borra el token de la cuenta y del teléfono y lo recuerda',
      () async {
    final p = AvisosDePrueba();
    await p.servicio.iniciarSesion('uid-1');

    await p.servicio.desactivar();

    expect(p.registro.dispositivos, isEmpty);
    expect(p.mensajeria.tokensBorrados, 1);
    expect(p.preferencias.desactivados, isTrue);
    expect(p.servicio.activos, isFalse);

    // Un token renovado después no vuelve a registrarse.
    p.mensajeria.renovados.add('token-renovado-0123456789abcdef');
    await pumpEventQueue();
    expect(p.registro.dispositivos, isEmpty);
  });

  test('cerrar sesión borra el dispositivo y el token, aunque algo falle',
      () async {
    final p = AvisosDePrueba();
    await p.servicio.iniciarSesion('uid-1');
    p.registro.fallarAlBorrar = true;
    p.mensajeria.fallarAlBorrar = true;

    await p.servicio.cerrarSesion();

    expect(p.registro.borrados, 1);
    expect(p.mensajeria.tokensBorrados, 1);
    expect(p.servicio.activos, isFalse);

    // Ya sin sesión, ni los mensajes ni los tokens nuevos hacen nada.
    p.mensajeria.renovados.add('token-renovado-0123456789abcdef');
    p.mensajeria.primerPlano.add(const AvisoPush(titulo: 'x', cuerpo: 'y'));
    await pumpEventQueue();
    expect(p.mostrador.mostrados, isEmpty);
    expect(await p.servicio.activar(), isFalse);
  });

  test('otra cuenta en el mismo teléfono registra su propio documento',
      () async {
    final p = AvisosDePrueba();
    await p.servicio.iniciarSesion('uid-1');
    await p.servicio.cerrarSesion();

    await p.servicio.iniciarSesion('uid-2');

    expect(p.registro.dispositivos.keys, ['uid-2']);
  });

  group('FirestoreRegistroDispositivos', () {
    test('guarda solo token, plataforma y actualizado en dispositivos/{uid}',
        () async {
      final firestore = FakeFirebaseFirestore();
      final registro = FirestoreRegistroDispositivos(firestore: firestore);

      await registro.guardar(
        'uid-1',
        token: MensajeriaFalsa.tokenDePrueba,
        plataforma: 'ios',
        actualizado: '2026-12-07T12:00:00.000Z',
      );

      final documento =
          await firestore.collection('dispositivos').doc('uid-1').get();
      expect(documento.data(), {
        'token': MensajeriaFalsa.tokenDePrueba,
        'plataforma': 'ios',
        'actualizado': '2026-12-07T12:00:00.000Z',
      });

      await registro.borrar('uid-1');
      expect(
        (await firestore.collection('dispositivos').doc('uid-1').get()).exists,
        isFalse,
      );
    });
  });
}
