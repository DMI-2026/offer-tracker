/// Límites y validaciones compartidas por todas las funciones de la app.
///
/// Deben coincidir con `apps/web/js/dominio/validacion.js` y con la API: un
/// dato que el formulario acepta no puede ser rechazado en otro lado.
class LimitesApp {
  const LimitesApp._();

  static const int nombreMin = 2;
  static const int nombreMax = 60;
  static const int correoMax = 254;
  static const int contrasenaMin = 10;
  static const int contrasenaMax = 64;

  /// Tope al iniciar sesión: el de Firebase. El de 64 es para contraseñas
  /// nuevas; una cuenta creada desde la web o la consola puede tener otra.
  static const int contrasenaLoginMax = 4096;
  static const int busquedaMax = 80;
  static const int productoMin = 2;
  static const int productoMax = 120;
  static const int tiendaMin = 2;
  static const int tiendaMax = 80;
  static const int descripcionMax = 500;
  static const int zonaMax = 80;
  static const int precioCentavosMax = 10000000000;

  /// D-17: tope de la foto reducida (JPEG) de un reporte. Su base64 pesa
  /// ~400 000 caracteres, por debajo del límite de 450 000 de `fotos` en
  /// `firestore.rules`.
  static const int fotoMaxBytes = 300000;
}

class Validadores {
  const Validadores._();

  /// Mensaje cuando el texto de un campo de precio (en pesos) no es válido.
  static const String mensajePrecioTexto =
      'Escribe el precio en pesos, por ejemplo 1299 o 1299.50.';

  static final RegExp _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _control = RegExp(r'[\u0000-\u001F\u007F]');
  static final RegExp _precio = RegExp(r'^\d+(\.\d{1,2})?$');

  static String limpiar(String valor) =>
      valor.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String recortar(String valor, int max) {
    final limpio = valor.trim();
    return limpio.length <= max ? limpio : limpio.substring(0, max).trim();
  }

  static bool _controla(String valor) => _control.hasMatch(valor);

  static String? correo(String valor) {
    final limpio = valor.trim();
    if (limpio.isEmpty ||
        limpio.length > LimitesApp.correoMax ||
        _controla(limpio) ||
        !_correo.hasMatch(limpio)) {
      return 'Escribe un correo válido.';
    }
    return null;
  }

  static String? contrasena(String valor, {String? correo}) {
    if (valor.length < LimitesApp.contrasenaMin) {
      return 'La contraseña debe tener al menos ${LimitesApp.contrasenaMin} caracteres.';
    }
    if (valor.length > LimitesApp.contrasenaMax) {
      return 'La contraseña no puede pasar de ${LimitesApp.contrasenaMax} caracteres.';
    }
    if (!RegExp(r'[a-z]').hasMatch(valor) ||
        !RegExp(r'[A-Z]').hasMatch(valor)) {
      return 'La contraseña debe incluir minúsculas y mayúsculas.';
    }
    if (!RegExp(r'[0-9]').hasMatch(valor)) {
      return 'La contraseña debe incluir al menos un número.';
    }
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(valor)) {
      return 'La contraseña debe incluir al menos un símbolo.';
    }
    final local = (correo ?? '').trim().toLowerCase().split('@').first;
    if (local.length >= 3 && valor.toLowerCase().contains(local)) {
      return 'La contraseña no debe contener tu correo.';
    }
    return null;
  }

  static String? nombre(String valor) {
    final limpio = valor.trim();
    if (limpio.length < LimitesApp.nombreMin ||
        limpio.length > LimitesApp.nombreMax ||
        _controla(limpio)) {
      return 'Escribe tu nombre (mínimo ${LimitesApp.nombreMin} letras).';
    }
    return null;
  }

  static String? producto(String valor) {
    final limpio = valor.trim();
    if (limpio.length < LimitesApp.productoMin ||
        limpio.length > LimitesApp.productoMax ||
        _controla(limpio)) {
      return 'El producto debe tener entre ${LimitesApp.productoMin} y '
          '${LimitesApp.productoMax} caracteres.';
    }
    return null;
  }

  static String? tienda(String valor) {
    final limpio = valor.trim();
    if (limpio.length < LimitesApp.tiendaMin ||
        limpio.length > LimitesApp.tiendaMax ||
        _controla(limpio)) {
      return 'La tienda debe tener entre ${LimitesApp.tiendaMin} y '
          '${LimitesApp.tiendaMax} caracteres.';
    }
    return null;
  }

  static String? descripcion(String valor) {
    final limpio = valor.trim();
    if (limpio.length > LimitesApp.descripcionMax || _controla(limpio)) {
      return 'La descripción no puede pasar de '
          '${LimitesApp.descripcionMax} caracteres.';
    }
    return null;
  }

  static String? zona(String valor) {
    final limpio = valor.trim();
    if (limpio.isEmpty ||
        limpio.length > LimitesApp.zonaMax ||
        _controla(limpio)) {
      return 'Zona inválida.';
    }
    return null;
  }

  static String? busqueda(String valor) {
    if (_controla(valor)) return 'La búsqueda contiene caracteres inválidos.';
    return null;
  }

  static bool precioCentavosValido(int valor) =>
      valor >= 1 && valor <= LimitesApp.precioCentavosMax;

  static String? precioCentavos(int valor) => precioCentavosValido(valor)
      ? null
      : 'El precio debe ser un entero positivo en centavos.';

  /// Convierte pesos escritos por el usuario a centavos, o null si no aplica.
  static int? precioDesdeTexto(String valor) {
    final limpio = valor.trim();
    if (!_precio.hasMatch(limpio)) return null;
    final numero = double.tryParse(limpio);
    if (numero == null || !numero.isFinite) return null;
    final centavos = (numero * 100).round();
    return precioCentavosValido(centavos) ? centavos : null;
  }
}
