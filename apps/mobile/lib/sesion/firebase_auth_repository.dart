import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../capacidades/servicio_sesion_segura.dart';
import 'auth_failure.dart';
import 'auth_repository.dart';
import 'usuario_sesion.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    ServicioSesionSegura? almacenSeguro,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance,
        _almacenSeguro = almacenSeguro ?? AlmacenSesionSegura();

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final ServicioSesionSegura _almacenSeguro;

  /// Idioma de los correos de Firebase (recuperación y verificación) y de la
  /// página a la que llevan sus enlaces. Si falla, el correo sale igual.
  Future<void> _correosEnEspanol() async {
    try {
      await _auth.setLanguageCode('es');
    } catch (_) {}
  }

  UsuarioSesion? _aUsuario(User? usuario) => usuario == null
      ? null
      : UsuarioSesion(
          id: usuario.uid,
          correo: usuario.email ?? '',
          nombre: usuario.displayName ?? '',
          correoVerificado: usuario.emailVerified,
        );

  @override
  Stream<UsuarioSesion?> get sesion => _auth.userChanges().map(_aUsuario);

  @override
  Future<UsuarioSesion?> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    try {
      final credencial = await _auth.signInWithEmailAndPassword(
        email: correo,
        password: contrasena,
      );
      final usuario = _aUsuario(credencial.user);
      if (usuario != null) await _almacenSeguro.guardarUid(usuario.id);
      return usuario;
    } on FirebaseException catch (error) {
      throw authFailureDesde(error.code);
    }
  }

  @override
  Future<UsuarioSesion?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async {
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(
        email: correo,
        password: contrasena,
      );
      final usuario = credencial.user!;
      try {
        await usuario.updateDisplayName(nombre);
        await _db.collection('usuarios').doc(usuario.uid).set({
          'correo': correo,
          'nombre': nombre,
        });
      } catch (_) {
        // No dejamos cuentas a medias si falla el perfil (sugerencia de revisión).
        try {
          await usuario.delete();
        } catch (_) {}
        rethrow;
      }
      // Verificación de correo: no bloquea el registro, pero la UI avisa si
      // no salió.
      var verificacionEnviada = true;
      try {
        await _correosEnEspanol();
        await usuario.sendEmailVerification();
      } catch (_) {
        verificacionEnviada = false;
      }
      await _almacenSeguro.guardarUid(usuario.uid);
      return UsuarioSesion(
        id: usuario.uid,
        correo: correo,
        nombre: nombre,
        correoVerificado: false,
        verificacionEnviada: verificacionEnviada,
      );
    } on FirebaseException catch (error) {
      throw authFailureDesde(error.code);
    }
  }

  @override
  Future<void> recuperarContrasena({required String correo}) async {
    try {
      await _correosEnEspanol();
      await _auth.sendPasswordResetEmail(email: correo.trim());
    } on FirebaseException catch (error) {
      // Sin la protección de enumeración de Firebase, una cuenta inexistente
      // responde user-not-found (y una deshabilitada, user-disabled). Se
      // tratan como éxito: la UI dice lo mismo exista o no la cuenta.
      if (error.code == 'user-not-found' || error.code == 'user-disabled') {
        return;
      }
      throw authFailureDesde(error.code);
    }
  }

  @override
  Future<void> reenviarVerificacion() async {
    final usuario = _auth.currentUser;
    if (usuario == null) throw const AuthDesconocida();
    try {
      await _correosEnEspanol();
      await usuario.sendEmailVerification();
    } on FirebaseException catch (error) {
      throw authFailureDesde(error.code);
    }
  }

  @override
  Future<bool> comprobarVerificacion() async {
    final usuario = _auth.currentUser;
    if (usuario == null) return false;
    try {
      await usuario.reload();
      final actualizado = _auth.currentUser;
      if (actualizado == null || !actualizado.emailVerified) return false;
      // El token anterior todavía trae email_verified == false; sin forzar
      // uno nuevo, las reglas seguirían rechazando la escritura por ~1 hora.
      await actualizado.getIdToken(true);
      return true;
    } on FirebaseException catch (error) {
      throw authFailureDesde(error.code);
    }
  }

  @override
  Future<void> cerrarSesion() async {
    try {
      await _auth.signOut();
    } finally {
      // Aunque signOut falle, el uid local no debe quedarse en el dispositivo.
      await _almacenSeguro.borrar();
    }
  }
}
