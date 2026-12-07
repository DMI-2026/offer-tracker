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

  /// Número para wa.me: solo dígitos y, si son 10 (número de México sin
  /// lada), se antepone el 52; wa.me exige el código de país.
  static String numeroWhatsApp(String valor) {
    final digitos = _soloDigitos(valor);
    return digitos.length == 10 ? '52$digitos' : digitos;
  }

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
    if (!esTelefonoValido(telefono)) return false;
    final numero = numeroWhatsApp(telefono);
    final uri = Uri.https('wa.me', '/$numero', {'text': mensaje});
    try {
      return await lanzar(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
