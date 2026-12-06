import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../capacidades/servicio_foto.dart';
import '../capacidades/servicio_ubicacion.dart';
import '../core/registro.dart';
import '../core/validacion.dart';
import '../core/validacion_imagen.dart';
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
    final error = Validadores.producto(producto) ??
        Validadores.tienda(tienda) ??
        (Validadores.precioDesdeTexto(precio) == null
            ? Validadores.mensajePrecioTexto
            : null);
    return error ?? '';
  }

  static String _validarReporte({
    required String producto,
    required String tienda,
    required int precioCentavos,
    required String descripcion,
    required String zona,
  }) {
    return Validadores.producto(producto) ??
        Validadores.tienda(tienda) ??
        Validadores.precioCentavos(precioCentavos) ??
        Validadores.descripcion(descripcion) ??
        Validadores.zona(zona) ??
        '';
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
    final invalido = _validarReporte(
      producto: producto,
      tienda: tienda,
      precioCentavos: precioCentavos,
      descripcion: descripcion,
      zona: zona,
    );
    if (invalido.isNotEmpty) {
      _error = invalido;
      _notificar();
      return false;
    }
    final id = _uuid.v4();
    try {
      var fotoUrl = '';
      if (foto != null) {
        await _fotos.subir(uid: _uid, reporteId: id, ruta: foto.ruta);
        fotoUrl = rutaFotoReporte(_uid, id);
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
    final invalido = _validarReporte(
      producto: producto,
      tienda: tienda,
      precioCentavos: precioCentavos,
      descripcion: descripcion,
      zona: zona,
    );
    if (invalido.isNotEmpty) {
      _error = invalido;
      _notificar();
      return false;
    }
    try {
      // Un reporte anterior a #49 puede traer un enlace con token: se
      // sustituye por la ruta en Storage al guardarlo.
      var fotoUrl =
          reporte.fotoUrl.isEmpty ? '' : rutaFotoReporte(_uid, reporte.id);
      if (foto != null) {
        await _fotos.subir(uid: _uid, reporteId: reporte.id, ruta: foto.ruta);
        fotoUrl = rutaFotoReporte(_uid, reporte.id);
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

  /// Bytes de la foto del reporte, leídos con la sesión del dueño (#49).
  /// Devuelve null si no se pudo descargar; el fallo se registra sin datos.
  Future<Uint8List?> descargarFoto(Reporte reporte) async {
    try {
      return await _fotos.descargar(uid: _uid, reporteId: reporte.id);
    } catch (error) {
      registrarFallo('No se pudo descargar la foto', error);
      return null;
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
    if (error is ImagenInvalidaException) return error.mensaje;
    final falla = error is NubeFailure ? error : nubeFailureDesde('$error');
    return switch (falla) {
      PermisoNube() => 'No tienes permiso para $accion este reporte.',
      ConexionNube() => 'Sin conexión: no se pudo $accion. Inténtalo de nuevo.',
      NubeDesconocida() => 'No se pudo $accion el reporte. Inténtalo de nuevo.',
    };
  }
}
