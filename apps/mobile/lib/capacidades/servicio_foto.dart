import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/validacion.dart';
import '../core/validacion_imagen.dart';
import 'estado_permiso.dart';

/// Foto ya reducida por el selector del sistema.
class FotoCapturada {
  const FotoCapturada({required this.ruta, required this.nombre});

  final String ruta;
  final String nombre;
}

/// P1: cámara o galería. La galería usa el selector del sistema, sin permisos
/// de almacenamiento (prohibidos por la regla 4.4 del enunciado).
abstract interface class ServicioFoto {
  Future<FotoCapturada?> tomarFoto();
  Future<FotoCapturada?> elegirDeGaleria();
  Future<EstadoPermiso> estadoCamara();
  Future<EstadoPermiso> solicitarCamara();
  Future<void> abrirAjustes();

  /// Motivo del último archivo rechazado (tipo o tamaño), o null si fue válido.
  String? get ultimoError;
}

class ServicioFotoDispositivo implements ServicioFoto {
  ServicioFotoDispositivo({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  String? _ultimoError;

  @override
  String? get ultimoError => _ultimoError;

  static EstadoPermiso _mapear(PermissionStatus estado) => switch (estado) {
        PermissionStatus.granted ||
        PermissionStatus.provisional =>
          EstadoPermiso.concedido,
        PermissionStatus.permanentlyDenied =>
          EstadoPermiso.denegadoPermanentemente,
        PermissionStatus.restricted => EstadoPermiso.noSoportado,
        _ => EstadoPermiso.denegado,
      };

  @override
  Future<EstadoPermiso> estadoCamara() async =>
      _mapear(await Permission.camera.status);

  @override
  Future<EstadoPermiso> solicitarCamara() async =>
      _mapear(await Permission.camera.request());

  @override
  Future<void> abrirAjustes() => openAppSettings();

  @override
  Future<FotoCapturada?> tomarFoto() async {
    _ultimoError = null;
    final estado = await estadoCamara();
    if (estado != EstadoPermiso.concedido) {
      final solicitado = await solicitarCamara();
      if (solicitado != EstadoPermiso.concedido) return null;
    }
    final xfile = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 70,
      preferredCameraDevice: CameraDevice.rear,
    );
    return _validar(
      xfile == null
          ? null
          : FotoCapturada(ruta: xfile.path, nombre: xfile.name),
    );
  }

  @override
  Future<FotoCapturada?> elegirDeGaleria() async {
    _ultimoError = null;
    // Sin READ_MEDIA_IMAGES: image_picker usa el selector de fotos del sistema.
    final xfile = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 70,
    );
    return _validar(
      xfile == null
          ? null
          : FotoCapturada(ruta: xfile.path, nombre: xfile.name),
    );
  }

  Future<FotoCapturada?> _validar(FotoCapturada? foto) async {
    if (foto == null) return null;
    final resultado = await validarArchivoImagen(foto.ruta);
    if (!resultado.valida) {
      _ultimoError = resultado.error;
      return null;
    }
    return foto;
  }
}

/// Ruta de la foto de un reporte en Storage. Es lo que se guarda en
/// `foto_url` (#49): sin token, solo se puede leer con la sesión del dueño.
String rutaFotoReporte(String uid, String reporteId) =>
    'fotos/$uid/$reporteId.jpg';

/// Almacenamiento de la foto en la nube, con ruta por dueño.
abstract interface class ServicioAlmacenamientoFotos {
  /// Sube la foto a [rutaFotoReporte]. No devuelve un enlace de descarga:
  /// un enlace con token deja ver la foto a quien lo tenga, sin reglas.
  Future<void> subir({
    required String uid,
    required String reporteId,
    required String ruta,
  });
  Future<void> borrar({required String uid, required String reporteId});

  /// Descarga la foto con la sesión del usuario, así que pasa por
  /// storage.rules (solo el dueño), a diferencia de un enlace con token.
  Future<Uint8List> descargar({required String uid, required String reporteId});
}

class AlmacenamientoFotosFirebase implements ServicioAlmacenamientoFotos {
  AlmacenamientoFotosFirebase({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  String _ruta(String uid, String id) => rutaFotoReporte(uid, id);

  @override
  Future<void> subir({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    // Defensa en profundidad: aunque la foto venga del selector, se vuelve a
    // validar que el contenido sea realmente una imagen y se declara su tipo
    // real (no el que sugiere la extensión).
    final validacion = await validarArchivoImagen(ruta);
    if (!validacion.valida) {
      throw ImagenInvalidaException(
        validacion.error ?? 'El archivo no es una imagen válida.',
      );
    }
    final referencia = _storage.ref(_ruta(uid, reporteId));
    await referencia.putFile(
      File(ruta),
      SettableMetadata(contentType: validacion.tipo!.mimeType),
    );
  }

  @override
  Future<void> borrar({required String uid, required String reporteId}) async {
    await _storage.ref(_ruta(uid, reporteId)).delete();
  }

  @override
  Future<Uint8List> descargar({
    required String uid,
    required String reporteId,
  }) async {
    final bytes = await _storage
        .ref(_ruta(uid, reporteId))
        .getData(LimitesApp.imagenMaxBytes);
    if (bytes == null) throw StateError('La foto no existe.');
    return bytes;
  }
}
