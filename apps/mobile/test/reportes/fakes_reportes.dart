import 'package:cazaofertas/reportes/repositorio_reportes.dart';
import 'package:cazaofertas/reportes/reporte.dart';

class RepositorioReportesFalso implements RepositorioReportes {
  RepositorioReportesFalso({List<Reporte>? iniciales, this.errorAlCrear})
      : reportes = List<Reporte>.of(iniciales ?? const []);

  final List<Reporte> reportes;
  final Object? errorAlCrear;
  int llamadasCrear = 0;
  int llamadasActualizar = 0;
  int llamadasBorrar = 0;

  @override
  Future<List<Reporte>> listar(String uid) async =>
      List.unmodifiable(reportes.where((reporte) => reporte.uid == uid));

  @override
  Future<void> crear(Reporte reporte) async {
    llamadasCrear++;
    if (errorAlCrear case final Object error) throw error;
    reportes.add(reporte);
  }

  @override
  Future<void> actualizar(Reporte reporte) async {
    llamadasActualizar++;
    final indice = reportes.indexWhere((r) => r.id == reporte.id);
    if (indice >= 0) reportes[indice] = reporte;
  }

  @override
  Future<void> borrar(String id) async {
    llamadasBorrar++;
    reportes.removeWhere((r) => r.id == id);
  }
}
