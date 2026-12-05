sealed class AuthFailure implements Exception {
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

class SinConexionAuth extends AuthFailure {
  const SinConexionAuth();
}

class AuthDesconocida extends AuthFailure {
  const AuthDesconocida();
}

AuthFailure authFailureDesde(String codigo) => switch (codigo) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'user-disabled' ||
      'invalid-email' =>
        const CredencialesInvalidas(),
      'email-already-in-use' => const CorreoYaRegistrado(),
      'weak-password' => const ContrasenaDebil(),
      'too-many-requests' => const DemasiadosIntentos(),
      'network-request-failed' => const SinConexionAuth(),
      _ => const AuthDesconocida(),
    };
