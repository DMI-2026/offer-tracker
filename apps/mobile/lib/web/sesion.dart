// Sesión con Firebase Auth por REST, igual que js/auth.js de la web.
// Misma llave pública y mismo proyecto (offer-tracker-10c).

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'datos.dart';

class ErrorAuth implements Exception {
  ErrorAuth(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

abstract final class Auth {
  static const _clave = 'AIzaSyD5OiyBVm8SHSooSjlI7Il58CXGd6aF4Z4';
  static const _base = 'https://identitytoolkit.googleapis.com/v1/';

  static Future<Sesion> iniciar(String correo, String contrasena) async {
    final r = await _post('accounts:signInWithPassword', {
      'email': correo.trim(),
      'password': contrasena,
      'returnSecureToken': true,
    });
    return Sesion(
      correo: '${r['email'] ?? correo}',
      nombre: '${r['displayName'] ?? ''}',
      verificado: false,
      idToken: '${r['idToken'] ?? ''}',
      refreshToken: '${r['refreshToken'] ?? ''}',
    );
  }

  static Future<Sesion> registrar(
      String nombre, String correo, String contrasena) async {
    final r = await _post('accounts:signUp', {
      'email': correo.trim(),
      'password': contrasena,
      'returnSecureToken': true,
    });
    final idToken = '${r['idToken'] ?? ''}';
    if (nombre.trim().isNotEmpty && idToken.isNotEmpty) {
      await _post('accounts:update', {
        'idToken': idToken,
        'displayName': nombre.trim(),
        'returnSecureToken': true,
      });
    }
    await _post('accounts:sendOobCode',
        {'requestType': 'VERIFY_EMAIL', 'idToken': idToken});
    return Sesion(
      correo: '${r['email'] ?? correo}',
      nombre: nombre.trim(),
      verificado: false,
      idToken: idToken,
      refreshToken: '${r['refreshToken'] ?? ''}',
    );
  }

  static Future<void> reenviarVerificacion(String idToken) async {
    await _post('accounts:sendOobCode',
        {'requestType': 'VERIFY_EMAIL', 'idToken': idToken});
  }

  static Future<void> recuperar(String correo) async {
    await _post('accounts:sendOobCode',
        {'requestType': 'PASSWORD_RESET', 'email': correo.trim()});
  }

  /// 0..4, igual que Auth.fuerzaContrasena de la web.
  static int fuerza(String valor) {
    if (valor.isEmpty) return 0;
    var nivel = 0;
    if (valor.length >= 10) nivel++;
    if (RegExp(r'[a-z]').hasMatch(valor) && RegExp(r'[A-Z]').hasMatch(valor)) {
      nivel++;
    }
    if (RegExp(r'\d').hasMatch(valor)) nivel++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(valor)) nivel++;
    return nivel.clamp(0, 4);
  }

  static Map<String, dynamic> validarRegistro(
      String nombre, String correo, String pass, String pass2) {
    if (nombre.trim().isEmpty) {
      return {'campo': 'nombre', 'mensaje': 'Escribe tu nombre.'};
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(correo.trim())) {
      return {'campo': 'correo', 'mensaje': 'Ese correo no parece válido.'};
    }
    if (pass.length < 10) {
      return {'campo': 'pass', 'mensaje': 'Usa al menos 10 caracteres.'};
    }
    if (pass.length > 64) {
      return {'campo': 'pass', 'mensaje': 'Máximo 64 caracteres.'};
    }
    if (fuerza(pass) < 3) {
      return {
        'campo': 'pass',
        'mensaje': 'Combina mayúscula, minúscula, número y símbolo.'
      };
    }
    if (pass != pass2) {
      return {'campo': 'pass2', 'mensaje': 'Las contraseñas no coinciden.'};
    }
    return const {};
  }

  static Future<Map<String, dynamic>> _post(
      String ruta, Map<String, dynamic> cuerpo) async {
    final respuesta = await http
        .post(
          Uri.parse('$_base$ruta?key=$_clave'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(cuerpo),
        )
        .timeout(const Duration(seconds: 15));
    final datos = jsonDecode(respuesta.body) as Map<String, dynamic>;
    if (respuesta.statusCode >= 400) {
      final codigo = '${(datos['error'] as Map?)?['message'] ?? 'UNKNOWN'}';
      throw ErrorAuth(_traducir(codigo));
    }
    return datos;
  }

  static String _traducir(String codigo) {
    if (codigo.startsWith('EMAIL_NOT_FOUND')) {
      return 'No existe una cuenta con ese correo.';
    }
    if (codigo.startsWith('INVALID_PASSWORD') ||
        codigo.startsWith('INVALID_LOGIN_CREDENTIALS')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (codigo.startsWith('EMAIL_EXISTS')) {
      return 'Ese correo ya tiene una cuenta.';
    }
    if (codigo.startsWith('WEAK_PASSWORD')) {
      return 'La contraseña es demasiado débil.';
    }
    if (codigo.startsWith('INVALID_EMAIL')) {
      return 'Ese correo no parece válido.';
    }
    if (codigo.startsWith('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      return 'Demasiados intentos. Espera un momento y vuelve a probar.';
    }
    if (codigo.startsWith('USER_DISABLED')) {
      return 'Esta cuenta está deshabilitada.';
    }
    if (codigo.startsWith('OPERATION_NOT_ALLOWED')) {
      return 'El acceso con correo no está habilitado.';
    }
    return 'No se pudo completar. Revisa tu conexión e inténtalo otra vez.';
  }
}
