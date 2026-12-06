/// URL de la API de Cazaofertas en el servidor de Oracle (D-11).
const urlApiProduccion = 'https://cazaofertas.duckdns.org';

/// URL de reemplazo cuando la configurada no sirve: la app abre igual y las
/// búsquedas en línea muestran su error en vez de tumbar el arranque.
final urlApiInvalida = Uri.parse('https://api-cazaofertas.invalid');

/// Decide la URL base de la API a partir de `--dart-define=API_BASE_URL`
/// ([definida]). Sin valor, la depuración usa la API local y el release el
/// servidor de producción. Solo se acepta https, salvo localhost o el
/// emulador de Android en depuración.
Uri resolverUrlApi(String definida, {required bool depuracion}) {
  final texto = definida.isNotEmpty
      ? definida
      : (depuracion ? 'http://localhost:3000' : urlApiProduccion);
  final base = Uri.tryParse(texto);
  if (base == null || base.host.isEmpty) return urlApiInvalida;
  final local = depuracion &&
      base.scheme == 'http' &&
      (base.host == 'localhost' || base.host == '10.0.2.2');
  if (base.scheme != 'https' && !local) return urlApiInvalida;
  return base;
}
