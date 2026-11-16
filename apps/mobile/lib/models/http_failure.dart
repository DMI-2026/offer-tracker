/// Jerarquía de errores de comunicación con el repositorio remoto.
sealed class HttpFailure {
  const HttpFailure();
}

class ConnectionFailure extends HttpFailure {
  const ConnectionFailure();
}

class ClientFailure extends HttpFailure {
  final int statusCode;
  const ClientFailure(this.statusCode);
}

class ServerFailure extends HttpFailure {
  final int statusCode;
  const ServerFailure(this.statusCode);
}

class UnknownFailure extends HttpFailure {
  final String mensaje;
  const UnknownFailure([this.mensaje = '']);
}
