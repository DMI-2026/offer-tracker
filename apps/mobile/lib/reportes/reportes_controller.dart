import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../capacidades/servicio_foto.dart';
import '../capacidades/servicio_ubicacion.dart';
import '../nube/repositorio_ofertas_nube.dart';
import 'repositorio_reportes.dart';
import 'reporte.dart';

/// Vista → controlador → repositorio → servicio. Las capacidades del dispositivo
/// llegan por constructor para poder sustituirlas por falsas en las pruebas.
class ReportesController extends ChangeNotifier {
  ReportesController({
    required RepositorioReportes repositorio,
    required ServicioAlmacenamientoFotos fotos,
    required String uid,
  })  : _repositorio = repositorio,
        _fotos = fotos,
        _uid = uid;

  final RepositorioReportes _repositorio;
  final ServicioAlmacenamientoFotos _fotos;
  final String _uid;
  final Uuid _uuid = const Uuid();

  List<Reporte> _reportes = const [];
  bool _cargando = false;
  String? _error;
  bool _disposed = false;

  List<Reporte> get reportes => _reportes;
  bool get cargando => _cargando;
  String? get error => _error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notificar() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  static String validar({
    required String producto,
    required String tienda,
    required String precio,
  }) {
    if (producto.trim().length < 2) {
      return 'Escribe el producto (mínimo 2 letras).';
    }
    if (tienda.trim().isEmpty) {
      return 'Escribe la tienda.';
    }
    final centavos = int.tryParse(precio.trim());
    if (centavos == null || centavos <= 0) {
      return 'El precio debe ser un entero positivo en centavos.';
    }
    return '';
  }

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _reportes = await _repositorio.listar(_uid);
    } catch (error) {
      _error = _mensaje(error, 'cargar');
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  Future<bool> crear({
    required String producto,
    required String tienda,
    required int precioCentavos,
    required String descripcion,
    required String zona,
    FotoCapturada? foto,
    PosicionAproximada? posicion,
  }) async {
    final id = _uuid.v4();
    try {
      String fotoUrl = '';
      if (foto != null) {
        fotoUrl = await _fotos.subir(uid: _uid, reporteId: id, ruta: foto.ruta);
      }
      final reporte = Reporte(
        id: id,
        uid: _uid,
        producto: producto.trim(),
        tienda: tienda.trim(),
        precioCentavos: precioCentavos,
        descripcion: descripcion.trim(),
        zona: zona.trim(),
        creado: DateTime.now().toIso8601String(),
        latitud: posicion == null
            ? null
            : double.parse(posicion.latitud.toStringAsFixed(3)),
        longitud: posicion == null
            ? null
            : double.parse(posicion.longitud.toStringAsFixed(3)),
        fotoUrl: fotoUrl,
      );
      await _repositorio.crear(reporte);
      await cargar();
      return true;
    } catch (error) {
      _error = _mensaje(error, 'guardar');
      _notificar();
      return false;
    }
  }

  Future<bool> actualizar({
    required Reporte reporte,
    required String producto,
    required String tienda,
    required int precioCentavos,
    required String descripcion,
    required String zona,
    FotoCapturada? foto,
  }) async {
    try {
      var fotoUrl = reporte.fotoUrl;
      if (foto != null) {
        fotoUrl = await _fotos.subir(
          uid: _uid,
          reporteId: reporte.id,
          ruta: foto.ruta,
        );
      }
      await _repositorio.actualizar(
        reporte.copiarCon(
          producto: producto.trim(),
          tienda: tienda.trim(),
          precioCentavos: precioCentavos,
          descripcion: descripcion.trim(),
          zona: zona.trim(),
          fotoUrl: fotoUrl,
        ),
      );
      await cargar();
      return true;
    } catch (error) {
      _error = _mensaje(error, 'actualizar');
      _notificar();
      return false;
    }
  }

  Future<bool> borrar(Reporte reporte) async {
    try {
      // Primero la foto; si falla, se registra y el documento se borra igual.
      if (reporte.fotoUrl.isNotEmpty) {
        try {
          await _fotos.borrar(uid: _uid, reporteId: reporte.id);
        } catch (error) {
          debugPrint(
            'No se pudo borrar la foto del reporte: '
            '${_mensaje(error, "borrar la foto")}',
          );
        }
      }
      await _repositorio.borrar(reporte.id);
      await cargar();
      return true;
    } catch (error) {
      _error = _mensaje(error, 'borrar');
      _notificar();
      return false;
    }
  }

  void limpiarError() {
    _error = null;
    _notificar();
  }

  String _mensaje(Object error, String accion) {
    final falla = error is NubeFailure ? error : nubeFailureDesde('$error');
    return switch (falla) {
      PermisoNube() => 'No tienes permiso para $accion este reporte.',
      ConexionNube() => 'Sin conexión: no se pudo $accion. Inténtalo de nuevo.',
      NubeDesconocida() => 'No se pudo $accion el reporte. Inténtalo de nuevo.',
    };
  }
}
