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
  Object? errorSiguiente;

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
    _actual = UsuarioSesion(id: 'uid-1', correo: correo, nombre: 'José');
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
    _actual = UsuarioSesion(id: 'uid-1', correo: correo, nombre: nombre);
    _sesion.add(_actual);
    return _actual;
  }

  @override
  Future<void> recuperarContrasena({required String correo}) async {
    llamadasRecuperacion++;
    if (errorSiguiente case final Object error) throw error;
  }

  @override
  Future<void> cerrarSesion() async {
    _actual = null;
    _sesion.add(null);
  }

  Future<void> cerrar() => _sesion.close();
}

class OfertasNubeFake implements RepositorioOfertasNube {
  OfertasNubeFake({this.errorAlCrear, List<OfertaNube>? iniciales})
      : ofertas = List<OfertaNube>.of(iniciales ?? const []);

  final Object? errorAlCrear;
  final List<OfertaNube> ofertas;

  @override
  Future<List<OfertaNube>> listar() async => List.unmodifiable(ofertas);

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
