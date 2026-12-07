import 'dart:async';

import 'package:cazaofertas/nube/oferta_nube.dart';
import 'package:cazaofertas/nube/repositorio_ofertas_nube.dart';
import 'package:cazaofertas/sesion/auth_repository.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';

class AuthRepositoryFake implements AuthRepository {
  AuthRepositoryFake({UsuarioSesion? inicial}) {
    _actual = inicial;
  }

  final _sesion = StreamController<UsuarioSesion?>.broadcast();
  UsuarioSesion? _actual;
  int llamadasRegistro = 0;
  int llamadasInicio = 0;
  int llamadasRecuperacion = 0;
  int llamadasReenvioVerificacion = 0;
  int llamadasComprobarVerificacion = 0;
  Object? errorSiguiente;

  /// Lo que respondería Firebase tras `reload()`: si el usuario ya abrió el
  /// enlace de verificación.
  bool verificadoEnServidor = false;

  /// Si el correo de verificación salió al registrar.
  bool verificacionEnviada = true;

  @override
  Stream<UsuarioSesion?> get sesion async* {
    yield _actual;
    yield* _sesion.stream;
  }

  @override
  Future<UsuarioSesion?> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    llamadasInicio++;
    if (errorSiguiente case final Object error) throw error;
    _actual = UsuarioSesion(
      id: 'uid-1',
      correo: correo,
      nombre: 'José',
      correoVerificado: true,
    );
    _sesion.add(_actual);
    return _actual;
  }

  @override
  Future<UsuarioSesion?> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) async {
    llamadasRegistro++;
    if (errorSiguiente case final Object error) throw error;
    // Igual que Firebase: una cuenta recién creada no tiene el correo verificado.
    _actual = UsuarioSesion(
      id: 'uid-1',
      correo: correo,
      nombre: nombre,
      correoVerificado: false,
      verificacionEnviada: verificacionEnviada,
    );
    _sesion.add(_actual);
    return _actual;
  }

  @override
  Future<void> recuperarContrasena({required String correo}) async {
    llamadasRecuperacion++;
    if (errorSiguiente case final Object error) throw error;
  }

  @override
  Future<void> reenviarVerificacion() async {
    llamadasReenvioVerificacion++;
    if (errorSiguiente case final Object error) throw error;
  }

  @override
  Future<bool> comprobarVerificacion() async {
    llamadasComprobarVerificacion++;
    if (errorSiguiente case final Object error) throw error;
    return verificadoEnServidor;
  }

  @override
  Future<void> cerrarSesion() async {
    _actual = null;
    _sesion.add(null);
  }

  Future<void> cerrar() => _sesion.close();
}

class OfertasNubeFake implements RepositorioOfertasNube {
  OfertasNubeFake({
    this.errorAlCrear,
    List<OfertaNube>? iniciales,
    this.editores = const {},
  }) : ofertas = List<OfertaNube>.of(iniciales ?? const []);

  final Object? errorAlCrear;
  final List<OfertaNube> ofertas;

  /// uids con documento `editores/{uid}` activo.
  final Set<String> editores;
  int lecturas = 0;

  @override
  Future<bool> esEditor(String uid) async => editores.contains(uid);

  @override
  Future<List<OfertaNube>> listar() async {
    lecturas++;
    return List.unmodifiable(ofertas);
  }

  @override
  Future<OfertaNube> crear(OfertaNube oferta) async {
    if (errorAlCrear case final Object error) throw error;
    final guardada = OfertaNube(
      id: 'oferta-${ofertas.length + 1}',
      producto: oferta.producto,
      tienda: oferta.tienda,
      precioCentavos: oferta.precioCentavos,
      moneda: oferta.moneda,
      activa: oferta.activa,
    );
    ofertas.add(guardada);
    return guardada;
  }
}
