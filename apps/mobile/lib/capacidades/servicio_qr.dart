/// O2: lector de códigos en vivo que ejecuta una acción del caso (buscar un
/// producto por su código). El widget del lector vive en `lector_qr_page.dart`;
/// aquí queda la lógica verificable sin cámara.
abstract interface class ServicioQr {
  String? normalizar(String? valor);
  bool esCodigoValido(String valor);
}

class ServicioQrDispositivo implements ServicioQr {
  static final RegExp _permitidos = RegExp(r'^[A-Za-z0-9\-_.]{4,40}$');

  @override
  String? normalizar(String? valor) {
    if (valor == null) return null;
    final limpio = valor.trim().toUpperCase();
    return limpio.isEmpty ? null : limpio;
  }

  @override
  bool esCodigoValido(String valor) => _permitidos.hasMatch(valor.trim());
}
