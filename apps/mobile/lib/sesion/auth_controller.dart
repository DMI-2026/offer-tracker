import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_failure.dart';
import 'auth_repository.dart';
import 'usuario_sesion.dart';
import '../core/validacion.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository) {
    _suscripcion = _repository.sesion.listen(
      (usuario) {
        _usuario = usuario;
        _inicializando = false;
        notifyListeners();
      },
      onError: (_) {
        _inicializando = false;
        _error = 'No pudimos comprobar tu sesión.';
        notifyListeners();
      },
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<UsuarioSesion?> _suscripcion;
  UsuarioSesion? _usuario;
  bool _inicializando = true;
  bool _cargando = false;
  String _error = '';
  String _aviso = '';

  static const _errorGenerico = 'No pudimos completar la operación.';

  UsuarioSesion? get usuario => _usuario;
  bool get inicializando => _inicializando;
  bool get cargando => _cargando;
  String get error => _error;

  static String? validarCorreo(String correo) => Validadores.correo(correo);

  static String? validarContrasena(String contrasena) =>
      Validadores.contrasena(contrasena);

  static String? validarNombre(String nombre) => Validadores.nombre(nombre);

  Future<bool> iniciarSesion({
    required String correo,
    required String contrasena,
  }) =>
      _ejecutar(
        [
          validarCorreo(correo),
          contrasena.isEmpty
              ? 'Escribe tu contraseña.'
              : (contrasena.length > LimitesApp.contrasenaLoginMax
                  ? 'Correo o contraseña incorrectos.'
                  : null),
        ],
        () => _repository.iniciarSesion(
          correo: correo.trim(),
          contrasena: contrasena,
        ),
      );

  Future<bool> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) =>
      _ejecutar(
        [
          validarNombre(nombre),
          validarCorreo(correo),
          Validadores.contrasena(contrasena, correo: correo),
        ],
        () async {
          final usuario = await _repository.registrar(
            correo: correo.trim(),
            contrasena: contrasena,
            nombre: nombre.trim(),
          );
          _aviso = usuario != null && !usuario.verificacionEnviada
              ? 'Cuenta creada, pero no pudimos enviar el correo de '
                  'verificación. Pídelo otra vez desde Reportes.'
              : 'Cuenta creada. Revisa tu correo para verificarla.';
          return usuario;
        },
      );

  /// Mensaje para mostrar una sola vez después de registrarse.
  String tomarAviso() {
    final aviso = _aviso;
    _aviso = '';
    return aviso;
  }

  Future<bool> recuperarContrasena(String correo) => _ejecutar([
        validarCorreo(correo),
      ], () => _repository.recuperarContrasena(correo: correo.trim()));

  /// #39: reenvía el enlace de verificación y devuelve el mensaje para la UI.
  Future<String> reenviarVerificacion() async {
    try {
      await _repository.reenviarVerificacion();
      final correo = _usuario?.correo ?? '';
      return correo.isEmpty
          ? 'Te enviamos un nuevo enlace de verificación.'
          : 'Te enviamos un nuevo enlace a $correo.';
    } on AuthFailure catch (falla) {
      return _mensaje(falla);
    } catch (_) {
      return _errorGenerico;
    }
  }

  /// #39: comprueba si el correo ya se verificó. Si es así, actualiza la sesión
  /// para que la UI desbloquee los reportes sin esperar otro evento de Auth.
  Future<String> comprobarVerificacion() async {
    try {
      final verificado = await _repository.comprobarVerificacion();
      if (!verificado) {
        return 'Todavía no vemos tu correo verificado. Abre el enlace que te '
            'enviamos y vuelve a intentarlo.';
      }
      final actual = _usuario;
      if (actual != null && !actual.correoVerificado) {
        _usuario = actual.conCorreoVerificado(true);
        notifyListeners();
      }
      return 'Correo verificado. Ya puedes guardar reportes y alertas.';
    } on AuthFailure catch (falla) {
      return _mensaje(falla);
    } catch (_) {
      return _errorGenerico;
    }
  }

  Future<bool> _ejecutar(
    List<String?> validaciones,
    Future<Object?> Function() accion,
  ) async {
    final invalido = validaciones.whereType<String>().firstOrNull;
    if (invalido != null) {
      _error = invalido;
      notifyListeners();
      return false;
    }
    _cargando = true;
    _error = '';
    notifyListeners();
    try {
      await accion();
      return true;
    } on AuthFailure catch (falla) {
      _error = _mensaje(falla);
      return false;
    } catch (_) {
      // PlatformException, tiempo agotado…: sin esto el error escapaba y la
      // pantalla no mostraba nada.
      _error = _errorGenerico;
      return false;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  String _mensaje(AuthFailure falla) => switch (falla) {
        CredencialesInvalidas() => 'Correo o contraseña incorrectos.',
        CorreoInvalido() => 'Escribe un correo válido.',
        CorreoYaRegistrado() => 'Ese correo ya está registrado.',
        ContrasenaDebil() => 'La contraseña no cumple los requisitos.',
        DemasiadosIntentos() => 'Espera un momento antes de intentar otra vez.',
        SinConexionAuth() => 'Revisa tu conexión e intenta de nuevo.',
        AuthDesconocida() => _errorGenerico,
      };

  void limpiarError() {
    _error = '';
    notifyListeners();
  }

  Future<void> cerrarSesion() => _repository.cerrarSesion();

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
