import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// S1: el identificador de la sesión vive en Keychain/Keystore. El token de
/// Firebase lo administra el SDK nativo; aquí no se guarda ningún token ni dato
/// personal, solo el uid para la recuperación de la sesión.
abstract interface class ServicioSesionSegura {
  Future<void> guardarUid(String uid);
  Future<String?> leerUid();
  Future<void> borrar();
}

class AlmacenSesionSegura implements ServicioSesionSegura {
  AlmacenSesionSegura({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _clave = 'cazaofertas.uid';
  final FlutterSecureStorage _storage;

  @override
  Future<void> guardarUid(String uid) =>
      _storage.write(key: _clave, value: uid);

  @override
  Future<String?> leerUid() => _storage.read(key: _clave);

  @override
  Future<void> borrar() => _storage.delete(key: _clave);
}
