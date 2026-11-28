import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_failure.dart';
import 'auth_repository.dart';
import 'usuario_sesion.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  UsuarioSesion? _aUsuario(User? usuario) => usuario == null
      ? null
      : UsuarioSesion(
          id: usuario.uid,
          correo: usuario.email ?? '',
          nombre: usuario.displayName ?? '',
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
      return _aUsuario(credencial.user);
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
      await usuario.updateDisplayName(nombre);
      await _db.collection('usuarios').doc(usuario.uid).set({
        'correo': correo,
        'nombre': nombre,
      });
      return UsuarioSesion(id: usuario.uid, correo: correo, nombre: nombre);
    } on FirebaseException catch (error) {
      throw authFailureDesde(error.code);
    }
  }

  @override
  Future<void> cerrarSesion() => _auth.signOut();
}
