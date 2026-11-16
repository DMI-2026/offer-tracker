/// Jerarquía de fallas de autenticación de la aplicación.
/// El ViewModel solo conoce estas fallas; nunca excepciones de Firebase.
sealed class AuthFailure {
  const AuthFailure();
}

class CredencialesInvalidas extends AuthFailure {
  const CredencialesInvalidas();
}

class CorreoYaRegistrado extends AuthFailure {
  const CorreoYaRegistrado();
}

class ContrasenaDebil extends AuthFailure {
  const ContrasenaDebil();
}

class DemasiadosIntentos extends AuthFailure {
  const DemasiadosIntentos();
}

class SinConexion extends AuthFailure {
  const SinConexion();
}

class OperacionNoPermitida extends AuthFailure {
  const OperacionNoPermitida();
}

class AuthDesconocida extends AuthFailure {
  const AuthDesconocida();
}
