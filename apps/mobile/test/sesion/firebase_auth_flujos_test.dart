import 'package:cazaofertas/capacidades/servicio_sesion_segura.dart';
import 'package:cazaofertas/sesion/auth_failure.dart';
import 'package:cazaofertas/sesion/firebase_auth_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

/// #52: inicio de sesión, registro y verificación de correo de
/// FirebaseAuthRepository. Auth es un doble mínimo y Firestore es
/// fake_cloud_firestore, así que se revisa el perfil que queda guardado.

class _UsuarioFalso implements User {
  _UsuarioFalso({
    this.displayName,
    this.emailVerified = false,
    this.verificadoTrasRecargar = false,
    this.errorVerificacion,
  });

  @override
  final String uid = 'uid-1';
  @override
  final String? email = 'ana@example.com';
  @override
  String? displayName;
  @override
  bool emailVerified;
  final bool verificadoTrasRecargar;
  final FirebaseAuthException? errorVerificacion;

  final llamadas = <String>[];

  @override
  Future<void> updateDisplayName(String? displayName) async {
    llamadas.add('updateDisplayName:$displayName');
    this.displayName = displayName;
  }

  @override
  Future<void> delete() async => llamadas.add('delete');

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    llamadas.add('sendEmailVerification');
    if (errorVerificacion case final FirebaseAuthException error) throw error;
  }

  @override
  Future<void> reload() async {
    llamadas.add('reload');
    emailVerified = verificadoTrasRecargar;
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    llamadas.add('getIdToken:$forceRefresh');
    return 'token';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CredencialFalsa implements UserCredential {
  _CredencialFalsa(this.user);

  @override
  final User? user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AuthFalsa implements FirebaseAuth {
  _AuthFalsa({this.usuario, this.error});

  /// Usuario que devuelven el inicio, el registro y [currentUser].
  final _UsuarioFalso? usuario;
  final FirebaseAuthException? error;
  final llamadas = <String>[];

  @override
  User? get currentUser => usuario;

  @override
  Future<void> setLanguageCode(String? languageCode) async {
    llamadas.add('idioma:$languageCode');
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    llamadas.add('signIn:$email');
    if (error case final FirebaseAuthException e) throw e;
    return _CredencialFalsa(usuario);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    llamadas.add('create:$email');
    if (error case final FirebaseAuthException e) throw e;
    return _CredencialFalsa(usuario);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AlmacenFalso implements ServicioSesionSegura {
  final guardados = <String>[];

  @override
  Future<void> borrar() async {}

  @override
  Future<void> guardarUid(String uid) async => guardados.add(uid);

  @override
  Future<String?> leerUid() async => null;
}

void main() {
  late FakeFirebaseFirestore db;
  late _AlmacenFalso almacen;

  setUp(() {
    db = FakeFirebaseFirestore();
    almacen = _AlmacenFalso();
  });

  FirebaseAuthRepository repositorio(_AuthFalsa auth) =>
      FirebaseAuthRepository(auth: auth, firestore: db, almacenSeguro: almacen);

  group('iniciarSesion', () {
    test('devuelve el usuario y guarda su uid en el almacén seguro', () async {
      final auth = _AuthFalsa(
        usuario: _UsuarioFalso(displayName: 'Ana', emailVerified: true),
      );

      final usuario = await repositorio(auth).iniciarSesion(
        correo: 'ana@example.com',
        contrasena: 'Segura123!',
      );

      expect(
        (usuario!.id, usuario.correo, usuario.nombre, usuario.correoVerificado),
        ('uid-1', 'ana@example.com', 'Ana', true),
      );
      expect(almacen.guardados, ['uid-1']);
      expect(auth.llamadas, ['signIn:ana@example.com']);
    });

    test('credenciales incorrectas: falla del dominio y no guarda uid',
        () async {
      final auth = _AuthFalsa(
        error: FirebaseAuthException(code: 'invalid-credential'),
      );

      await expectLater(
        repositorio(auth).iniciarSesion(
          correo: 'ana@example.com',
          contrasena: 'Equivocada1!',
        ),
        throwsA(isA<AuthFailure>()),
      );
      expect(almacen.guardados, isEmpty);
    });
  });

  group('registrar', () {
    test(
        'crea el perfil, pone el nombre, envía la verificación y guarda el uid',
        () async {
      final usuario = _UsuarioFalso();
      final auth = _AuthFalsa(usuario: usuario);

      final sesion = await repositorio(auth).registrar(
        correo: 'ana@example.com',
        contrasena: 'Segura123!',
        nombre: 'Ana',
      );

      expect(
        (sesion!.id, sesion.correo, sesion.nombre, sesion.correoVerificado),
        ('uid-1', 'ana@example.com', 'Ana', false),
      );
      final perfil = await db.collection('usuarios').doc('uid-1').get();
      expect(perfil.data(), {'correo': 'ana@example.com', 'nombre': 'Ana'});
      expect(
          usuario.llamadas, ['updateDisplayName:Ana', 'sendEmailVerification']);
      expect(almacen.guardados, ['uid-1']);
      expect(sesion.verificacionEnviada, isTrue);
      // El correo de verificación sale en español.
      expect(auth.llamadas, contains('idioma:es'));
    });

    test('si no se puede guardar el perfil, borra la cuenta recién creada',
        () async {
      final usuario = _UsuarioFalso();
      whenCalling(Invocation.method(#set, null))
          .on(db.collection('usuarios').doc('uid-1'))
          .thenThrow(
            FirebaseException(
                plugin: 'cloud_firestore', code: 'permission-denied'),
          );

      await expectLater(
        repositorio(_AuthFalsa(usuario: usuario)).registrar(
          correo: 'ana@example.com',
          contrasena: 'Segura123!',
          nombre: 'Ana',
        ),
        throwsA(isA<AuthFailure>()),
      );
      expect(usuario.llamadas, ['updateDisplayName:Ana', 'delete']);
      expect(almacen.guardados, isEmpty);
    });

    test('si el envío de la verificación falla, el registro sigue', () async {
      final usuario = _UsuarioFalso(
        errorVerificacion: FirebaseAuthException(code: 'too-many-requests'),
      );

      final sesion = await repositorio(_AuthFalsa(usuario: usuario)).registrar(
        correo: 'ana@example.com',
        contrasena: 'Segura123!',
        nombre: 'Ana',
      );

      expect(sesion!.id, 'uid-1');
      expect(almacen.guardados, ['uid-1']);
      expect(usuario.llamadas, isNot(contains('delete')));
      // La UI necesita saberlo para no decir «revisa tu correo».
      expect(sesion.verificacionEnviada, isFalse);
    });

    test('correo ya registrado: falla del dominio sin crear perfil', () async {
      final auth = _AuthFalsa(
        error: FirebaseAuthException(code: 'email-already-in-use'),
      );

      await expectLater(
        repositorio(auth).registrar(
          correo: 'ana@example.com',
          contrasena: 'Segura123!',
          nombre: 'Ana',
        ),
        throwsA(isA<AuthFailure>()),
      );
      expect((await db.collection('usuarios').get()).docs, isEmpty);
    });
  });

  group('verificación de correo', () {
    test('reenviar sin sesión falla con AuthDesconocida', () async {
      await expectLater(
        repositorio(_AuthFalsa()).reenviarVerificacion(),
        throwsA(isA<AuthDesconocida>()),
      );
    });

    test('reenviar con sesión envía el correo', () async {
      final usuario = _UsuarioFalso();
      final auth = _AuthFalsa(usuario: usuario);
      await repositorio(auth).reenviarVerificacion();
      expect(usuario.llamadas, ['sendEmailVerification']);
      expect(auth.llamadas, contains('idioma:es'));
    });

    test('comprobar: si ya verificó, recarga y fuerza un token nuevo',
        () async {
      final usuario = _UsuarioFalso(verificadoTrasRecargar: true);

      final verificado = await repositorio(_AuthFalsa(usuario: usuario))
          .comprobarVerificacion();

      expect(verificado, isTrue);
      expect(usuario.llamadas, ['reload', 'getIdToken:true']);
    });

    test('comprobar: si aún no verifica, no pide token nuevo', () async {
      final usuario = _UsuarioFalso();

      final verificado = await repositorio(_AuthFalsa(usuario: usuario))
          .comprobarVerificacion();

      expect(verificado, isFalse);
      expect(usuario.llamadas, ['reload']);
    });

    test('comprobar sin sesión devuelve false', () async {
      expect(await repositorio(_AuthFalsa()).comprobarVerificacion(), isFalse);
    });
  });
}
