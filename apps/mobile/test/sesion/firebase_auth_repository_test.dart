import 'package:cazaofertas/capacidades/servicio_sesion_segura.dart';
import 'package:cazaofertas/sesion/auth_failure.dart';
import 'package:cazaofertas/sesion/firebase_auth_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

/// Dobles mínimos: solo implementan lo que usa cada prueba; cualquier otra
/// llamada falla con NoSuchMethodError y la prueba lo delataría.
class _AuthFalsa implements FirebaseAuth {
  _AuthFalsa({this.errorRecuperacion, this.errorCierre});

  final FirebaseAuthException? errorRecuperacion;
  final Object? errorCierre;
  final correosRecuperacion = <String>[];
  var cierres = 0;
  String? idioma;
  String? idiomaAlEnviar;

  @override
  Future<void> setLanguageCode(String? languageCode) async {
    idioma = languageCode;
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    correosRecuperacion.add(email);
    idiomaAlEnviar = idioma;
    if (errorRecuperacion case final FirebaseAuthException error) throw error;
  }

  @override
  Future<void> signOut() async {
    cierres++;
    if (errorCierre case final Object error) throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FirestoreFalso implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AlmacenFalso implements ServicioSesionSegura {
  var borrados = 0;

  @override
  Future<void> borrar() async => borrados++;

  @override
  Future<void> guardarUid(String uid) async {}

  @override
  Future<String?> leerUid() async => null;
}

void main() {
  FirebaseAuthRepository repositorio(_AuthFalsa auth, _AlmacenFalso almacen) =>
      FirebaseAuthRepository(
        auth: auth,
        firestore: _FirestoreFalso(),
        almacenSeguro: almacen,
      );

  group('recuperar contraseña no revela si la cuenta existe', () {
    test('una cuenta inexistente se responde como éxito', () async {
      final auth = _AuthFalsa(
        errorRecuperacion: FirebaseAuthException(code: 'user-not-found'),
      );

      await repositorio(auth, _AlmacenFalso())
          .recuperarContrasena(correo: ' nadie@utez.edu.mx ');

      expect(auth.correosRecuperacion, ['nadie@utez.edu.mx']);
    });

    test('una cuenta deshabilitada también se responde como éxito', () async {
      final auth = _AuthFalsa(
        errorRecuperacion: FirebaseAuthException(code: 'user-disabled'),
      );

      await repositorio(auth, _AlmacenFalso())
          .recuperarContrasena(correo: 'baja@utez.edu.mx');

      expect(auth.correosRecuperacion, ['baja@utez.edu.mx']);
    });

    test('el correo se pide en español (correo y página del enlace)', () async {
      final auth = _AuthFalsa();

      await repositorio(auth, _AlmacenFalso())
          .recuperarContrasena(correo: 'jose@utez.edu.mx');

      expect(auth.idiomaAlEnviar, 'es');
    });

    test('una cuenta existente también termina sin error', () async {
      final auth = _AuthFalsa();

      await repositorio(auth, _AlmacenFalso())
          .recuperarContrasena(correo: 'jose@utez.edu.mx');

      expect(auth.correosRecuperacion, ['jose@utez.edu.mx']);
    });

    test('los demás errores sí se informan (p. ej. demasiados intentos)',
        () async {
      final auth = _AuthFalsa(
        errorRecuperacion: FirebaseAuthException(code: 'too-many-requests'),
      );

      expect(
        () => repositorio(auth, _AlmacenFalso())
            .recuperarContrasena(correo: 'jose@utez.edu.mx'),
        throwsA(isA<DemasiadosIntentos>()),
      );
    });
  });

  test('cerrar sesión borra el uid local aunque signOut falle', () async {
    final auth = _AuthFalsa(
      errorCierre: FirebaseAuthException(code: 'network-request-failed'),
    );
    final almacen = _AlmacenFalso();

    await expectLater(
      repositorio(auth, almacen).cerrarSesion(),
      throwsA(isA<FirebaseAuthException>()),
    );

    expect(auth.cierres, 1);
    expect(almacen.borrados, 1);
  });
}
