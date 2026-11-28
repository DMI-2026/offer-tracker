import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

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
}

class ServicioFotoDispositivo implements ServicioFoto {
  ServicioFotoDispositivo({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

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
    return xfile == null
        ? null
        : FotoCapturada(ruta: xfile.path, nombre: xfile.name);
  }

  @override
  Future<FotoCapturada?> elegirDeGaleria() async {
    // Sin READ_MEDIA_IMAGES: image_picker usa el selector de fotos del sistema.
    final xfile = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 70,
    );
    return xfile == null
        ? null
        : FotoCapturada(ruta: xfile.path, nombre: xfile.name);
  }
}

/// Almacenamiento de la foto en la nube, con ruta por dueño.
abstract interface class ServicioAlmacenamientoFotos {
  Future<String> subir({
    required String uid,
    required String reporteId,
    required String ruta,
  });
  Future<void> borrar({required String uid, required String reporteId});
}

class AlmacenamientoFotosFirebase implements ServicioAlmacenamientoFotos {
  AlmacenamientoFotosFirebase({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  String _ruta(String uid, String id) => 'fotos/$uid/$id.jpg';

  @override
  Future<String> subir({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    final referencia = _storage.ref(_ruta(uid, reporteId));
    final tarea = await referencia.putFile(File(ruta));
    return tarea.ref.getDownloadURL();
  }

  @override
  Future<void> borrar({required String uid, required String reporteId}) async {
    await _storage.ref(_ruta(uid, reporteId)).delete();
  }
}
