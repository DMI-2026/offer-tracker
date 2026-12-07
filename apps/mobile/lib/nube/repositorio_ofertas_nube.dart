import 'package:firebase_core/firebase_core.dart';

import 'oferta_nube.dart';

sealed class NubeFailure implements Exception {
  const NubeFailure();
}

class PermisoNube extends NubeFailure {
  const PermisoNube();
}

class ConexionNube extends NubeFailure {
  const ConexionNube();
}

class NubeDesconocida extends NubeFailure {
  const NubeDesconocida();
}

NubeFailure nubeFailureDesde(String codigo) => switch (codigo) {
      'permission-denied' => const PermisoNube(),
      'unavailable' || 'deadline-exceeded' => const ConexionNube(),
      _ => const NubeDesconocida(),
    };

/// Traduce cualquier error de un repositorio de Firestore. De una
/// [FirebaseException] se usa `code` (como `FirestoreOfertasRepository`); antes
/// se pasaba el texto de la excepción y nunca coincidía con un código.
NubeFailure nubeFailureDeError(Object error) => switch (error) {
      NubeFailure() => error,
      FirebaseException(:final code) => nubeFailureDesde(code),
      _ => const NubeDesconocida(),
    };

abstract interface class RepositorioOfertasNube {
  Future<List<OfertaNube>> listar();
  Future<OfertaNube> crear(OfertaNube oferta);

  /// Si la cuenta está en `editores/{uid}` con `activo == true` (lo mismo que
  /// exige `esEditor()` en firestore.rules para escribir en `ofertas`).
  Future<bool> esEditor(String uid);
}
