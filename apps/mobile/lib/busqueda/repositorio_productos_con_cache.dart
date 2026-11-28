import 'repositorio_productos.dart';

/// F7: conserva el último resultado por consulta. Si la red falla, devuelve la
/// última respuesta válida en lugar de cerrar la pantalla.
class RepositorioProductosConCache implements RepositorioProductos {
  RepositorioProductosConCache(this._repositorio);

  final RepositorioProductos _repositorio;
  final Map<String, List<Oferta>> _cache = {};

  String _clave(String consulta) => consulta.trim().toLowerCase();

  bool tieneCache(String consulta) => _cache.containsKey(_clave(consulta));

  List<Oferta>? obtenerCache(String consulta) {
    final valor = _cache[_clave(consulta)];
    return valor == null ? null : List.unmodifiable(valor);
  }

  @override
  Future<List<Oferta>> buscar(String consulta) async {
    try {
      final ofertas = await _repositorio.buscar(consulta);
      if (ofertas.isNotEmpty || tieneCache(consulta)) {
        _cache[_clave(consulta)] = List.of(ofertas);
      }
      return ofertas;
    } catch (error) {
      final guardadas = obtenerCache(consulta);
      if (guardadas != null) return guardadas;
      rethrow;
    }
  }
}
