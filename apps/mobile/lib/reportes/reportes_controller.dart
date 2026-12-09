import 'package:flutter/foundation.dart';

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
///
/// D-13: el reporte va a Firestore sin foto; la foto opcional se guarda solo
/// en este teléfono con [ServicioAlmacenamientoFotos].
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

  List<Reporte> _reportes = const [];
  Set<String> _conFoto = const {};
  bool _cargando = false;
  String? _error;
  bool _disposed = false;

  List<Reporte> get reportes => _reportes;
  bool get cargando => _cargando;
  String? get error => _error;

  /// La foto del reporte está en este teléfono. Solo se buscan fotos del
  /// `uid` de la sesión, así que nunca se muestran las de otra cuenta.
  bool tieneFoto(Reporte reporte) => _conFoto.contains(reporte.id);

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
      _conFoto = await _buscarFotos(_reportes);
    } catch (error) {
      _error = _mensaje(error, 'cargar');
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  Future<Set<String>> _buscarFotos(List<Reporte> reportes) async {
    final ids = <String>{};
    for (final reporte in reportes) {
      try {
        if (await _fotos.existe(uid: _uid, reporteId: reporte.id)) {
          ids.add(reporte.id);
        }
      } catch (error) {
        registrarFallo('No se pudo revisar la foto local', error);
      }
    }
    return ids;
  }

  /// #39: las reglas solo aceptan ids `{uid}_0` a `{uid}_99`, así que se elige
  /// la primera ranura libre. Así el tope de 100 se cumple también en el
  /// servidor y no solo en el teléfono.
  Future<String?> _siguienteId() async {
    var actuales = _reportes;
    if (actuales.isEmpty) {
      try {
        actuales = await _repositorio.listar(_uid);
      } catch (_) {
        // Sin lista previa se intenta desde la ranura 0.
      }
    }
    final usados = actuales.map((reporte) => reporte.id).toSet();
    for (var i = 0; i < 100; i++) {
      final id = '${_uid}_$i';
      if (!usados.contains(id)) return id;
    }
    return null;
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
    final id = await _siguienteId();
    if (id == null) {
      _error =
          'Alcanzaste el límite de 100 reportes. Borra uno para crear otro.';
      _notificar();
      return false;
    }
    try {
      // Primero la foto: si no es una imagen válida no se guarda el reporte.
      if (foto != null) {
        await _fotos.guardar(uid: _uid, reporteId: id, ruta: foto.ruta);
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
      );
      try {
        await _repositorio.crear(reporte);
      } catch (_) {
        // Sin reporte en la nube, la foto local quedaría huérfana.
        if (foto != null) await _borrarFoto(id);
        rethrow;
      }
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
      if (foto != null) {
        await _fotos.guardar(uid: _uid, reporteId: reporte.id, ruta: foto.ruta);
      }
      await _repositorio.actualizar(
        reporte.copiarCon(
          producto: producto.trim(),
          tienda: tienda.trim(),
          precioCentavos: precioCentavos,
          descripcion: descripcion.trim(),
          zona: zona.trim(),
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

  /// Bytes de la foto guardada en este teléfono, o null si no está o no se
  /// pudo leer (el fallo se registra sin datos).
  Future<Uint8List?> leerFoto(Reporte reporte) async {
    try {
      return await _fotos.leer(uid: _uid, reporteId: reporte.id);
    } catch (error) {
      registrarFallo('No se pudo leer la foto', error);
      return null;
    }
  }

  Future<bool> borrar(Reporte reporte) async {
    try {
      await _repositorio.borrar(reporte.id);
      // La foto local se borra con su reporte; si falla, se registra y el
      // borrado del reporte sigue siendo un éxito.
      await _borrarFoto(reporte.id);
      await cargar();
      return true;
    } catch (error) {
      _error = _mensaje(error, 'borrar');
      _notificar();
      return false;
    }
  }

  Future<void> _borrarFoto(String reporteId) async {
    try {
      await _fotos.borrar(uid: _uid, reporteId: reporteId);
    } catch (error) {
      registrarFallo('No se pudo borrar la foto local', error);
    }
  }

  void limpiarError() {
    _error = null;
    _notificar();
  }

  String _mensaje(Object error, String accion) {
    if (error is ImagenInvalidaException) return error.mensaje;
    final falla = nubeFailureDeError(error);
    return switch (falla) {
      PermisoNube() => 'No tienes permiso para $accion este reporte.',
      ConexionNube() => 'Sin conexión: no se pudo $accion. Inténtalo de nuevo.',
      NubeDesconocida() => 'No se pudo $accion el reporte. Inténtalo de nuevo.',
    };
  }
}
