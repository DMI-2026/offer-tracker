import 'package:url_launcher/url_launcher.dart';

/// O7: contacto y comunicación sin READ_CONTACTS ni CALL_PHONE. Se abre el
/// selector del sistema (o un número escrito por el usuario) con wa.me.
abstract interface class ServicioContacto {
  bool esTelefonoValido(String valor);
  Future<bool> enviarMensaje({
    required String telefono,
    required String mensaje,
  });
}

class ServicioContactoSistema implements ServicioContacto {
  ServicioContactoSistema({this.lanzar = launchUrl});

  final Future<bool> Function(Uri url, {LaunchMode mode}) lanzar;

  static String _soloDigitos(String valor) =>
      valor.replaceAll(RegExp(r'\D'), '');

  @override
  bool esTelefonoValido(String valor) {
    final digitos = _soloDigitos(valor);
    return digitos.length >= 10 && digitos.length <= 15;
  }

  @override
  Future<bool> enviarMensaje({
    required String telefono,
    required String mensaje,
  }) async {
    final digitos = _soloDigitos(telefono);
    if (!esTelefonoValido(digitos)) return false;
    final uri = Uri.https('wa.me', '/$digitos', {'text': mensaje});
    try {
      return await lanzar(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
