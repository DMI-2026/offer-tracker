import 'oferta_nivelacion.dart';

// IA: Repositorio falso propuesto con ChatGPT y revisado para la T3.
class RepositorioOfertasFalso {
  RepositorioOfertasFalso({
    this.espera = const Duration(seconds: 2),
  });

  final Duration espera;
  int _llamadas = 0;

  Future<List<OfertaNivelacion>> obtener() async {
    await Future<void>.delayed(espera);
    _llamadas++;

    if (_llamadas == 1) {
      throw Exception('Sin conexión');
    }

    return const [
      OfertaNivelacion(
        producto: 'Audífonos Bluetooth',
        tienda: 'Amazon',
        precioCentavos: 44900,
      ),
      OfertaNivelacion(
        producto: 'Monitor 24 pulgadas',
        tienda: 'Cyberpuerta',
        precioCentavos: 219900,
      ),
      OfertaNivelacion(
        producto: 'Control inalámbrico',
        tienda: 'Mercado Libre',
        precioCentavos: 89900,
      ),
      OfertaNivelacion(
        producto: 'Teclado mecánico',
        tienda: 'DDTech',
        precioCentavos: 129900,
      ),
      OfertaNivelacion(
        producto: 'Smartwatch deportivo',
        tienda: 'Walmart',
        precioCentavos: 74900,
      ),
    ];
  }
}
