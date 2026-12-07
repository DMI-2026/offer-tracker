import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/capacidades/servicio_contacto.dart';
import 'package:cazaofertas/capacidades/servicio_qr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

import 'fakes_capacidades.dart';

void main() {
  test('los tres estados del permiso tienen texto en español', () {
    expect(EstadoPermiso.concedido.texto, 'Concedido');
    expect(EstadoPermiso.denegado.texto, 'Denegado');
    expect(
      EstadoPermiso.denegadoPermanentemente.texto,
      'Denegado permanentemente',
    );
    expect(EstadoPermiso.denegado.puedePedir, isTrue);
    expect(EstadoPermiso.denegadoPermanentemente.puedePedir, isFalse);
  });

  test('el escáner normaliza y valida códigos antes de buscar', () {
    final servicio = ServicioQrDispositivo();
    expect(servicio.normalizar('  abc-123 '), 'ABC-123');
    expect(servicio.normalizar('   '), isNull);
    expect(servicio.esCodigoValido('ABC-123'), isTrue);
    expect(servicio.esCodigoValido('AB'), isFalse);
    expect(servicio.esCodigoValido('ABC 123'), isFalse);
  });

  test('O7 usa wa.me sin permisos de contactos y valida el teléfono', () async {
    final servicio = ServicioContactoSistema(
      lanzar: (uri, {mode = LaunchMode.platformDefault}) async {
        expect(uri.host, 'wa.me');
        return true;
      },
    );

    expect(servicio.esTelefonoValido('55 1234 5678'), isTrue);
    expect(servicio.esTelefonoValido('123'), isFalse);
    expect(
      await servicio.enviarMensaje(telefono: '55 1234 5678', mensaje: 'Oferta'),
      isTrue,
    );
  });

  test('O7: un número de México a 10 dígitos se envía con la lada 52',
      () async {
    final abiertas = <Uri>[];
    final servicio = ServicioContactoSistema(
      lanzar: (uri, {mode = LaunchMode.platformDefault}) async {
        abiertas.add(uri);
        return true;
      },
    );

    await servicio.enviarMensaje(telefono: '55 1234 5678', mensaje: 'Oferta');
    await servicio.enviarMensaje(telefono: '+52 55 1234 5678', mensaje: 'x');
    await servicio.enviarMensaje(telefono: '1 202 555 0123', mensaje: 'x');

    expect(abiertas.map((uri) => uri.path).toList(), [
      '/525512345678',
      '/525512345678',
      '/12025550123',
    ]);
    expect(abiertas.first.queryParameters['text'], 'Oferta');
  });

  test(
    'la negación permanente no otorga el permiso (alternativa manual)',
    () async {
      final foto = FotoFalsa(estado: EstadoPermiso.denegadoPermanentemente);
      expect(
        await foto.solicitarCamara(),
        EstadoPermiso.denegadoPermanentemente,
      );
      expect(await foto.tomarFoto(), isNull);
      expect(await foto.elegirDeGaleria(), isNotNull);
    },
  );
}
