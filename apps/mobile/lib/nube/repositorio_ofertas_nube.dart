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

abstract interface class RepositorioOfertasNube {
  Future<List<OfertaNube>> listar();
  Future<OfertaNube> crear(OfertaNube oferta);
}
