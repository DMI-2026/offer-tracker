import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/validacion_imagen.dart';
import 'estado_permiso.dart';

/// D-17: la foto se reduce al elegirla (ancho máximo y calidad JPEG) antes de
/// subirla; si aun así pasa de `LimitesApp.fotoMaxBytes` se rechaza.
const double fotoAnchoMax = 1024;
const int fotoCalidad = 60;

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
      maxWidth: fotoAnchoMax,
      imageQuality: fotoCalidad,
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
      maxWidth: fotoAnchoMax,
      imageQuality: fotoCalidad,
    );
    return _validar(
      xfile == null
          ? null
          : FotoCapturada(ruta: xfile.path, nombre: xfile.name),
    );
  }

  Future<FotoCapturada?> _validar(FotoCapturada? foto) async {
    if (foto == null) return null;
    final resultado = await validarFotoReporte(foto.ruta);
    if (!resultado.valida) {
      _ultimoError = resultado.error;
      return null;
    }
    return foto;
  }
}

/// Solo letras, números, `-` y `_`: así un id no puede traer `/`, `\` ni
/// `..` y la ruta nunca sale de `fotos_reportes/`.
final RegExp _idSeguro = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

/// Segmentos de la ruta local de la foto de un reporte (D-13):
/// `fotos_reportes/{uid}/{reporteId}.jpg`, dentro del directorio privado de
/// la app. Se arma solo con ids validados, nunca con una ruta del usuario.
/// Lanza [ArgumentError] si algún id no es seguro.
List<String> segmentosFotoLocal(String uid, String reporteId) {
  for (final id in [uid, reporteId]) {
    if (!_idSeguro.hasMatch(id)) {
      throw ArgumentError.value(id, 'id', 'Identificador no válido.');
    }
  }
  return ['fotos_reportes', uid, '$reporteId.jpg'];
}

/// D-17: la foto del reporte se sube a Firestore (`fotos/{reporteId}`) y solo
/// su dueño la ve; el teléfono conserva una copia como caché (D-13). Se borra
/// con el reporte.
abstract interface class ServicioAlmacenamientoFotos {
  /// Valida la imagen de [ruta] (JPEG real y tope de tamaño) y la guarda.
  /// Lanza [ImagenInvalidaException] si no es válida.
  Future<void> guardar({
    required String uid,
    required String reporteId,
    required String ruta,
  });
  Future<void> borrar({required String uid, required String reporteId});

  /// Si la foto está en este teléfono (copia local; los reportes nuevos usan
  /// `con_foto` para saber si hay foto en la nube).
  Future<bool> existe({required String uid, required String reporteId});

  /// Bytes de la foto (copia local o, si no está, la de la nube), o null si
  /// no existe en ningún lado.
  Future<Uint8List?> leer({required String uid, required String reporteId});

  /// Reportes anteriores a D-17 tienen la foto solo en este teléfono: sube esa
  /// copia a la nube. Devuelve false si no hay copia local que subir.
  Future<bool> subirCopiaLocal({
    required String uid,
    required String reporteId,
  });
}

class AlmacenamientoFotosLocal implements ServicioAlmacenamientoFotos {
  AlmacenamientoFotosLocal({Future<Directory> Function()? directorioBase})
      : _directorioBase = directorioBase ?? getApplicationDocumentsDirectory;

  /// Directorio privado de la app (`getApplicationDocumentsDirectory`); en
  /// las pruebas, uno temporal.
  final Future<Directory> Function() _directorioBase;

  Future<File> _archivo(String uid, String reporteId) async {
    final segmentos = segmentosFotoLocal(uid, reporteId);
    final base = await _directorioBase();
    return File([base.path, ...segmentos].join(Platform.pathSeparator));
  }

  @override
  Future<void> guardar({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    final destino = await _archivo(uid, reporteId);
    // Aunque la foto venga del selector, se vuelve a validar que el contenido
    // sea realmente una imagen reducida (JPEG de a lo más fotoMaxBytes).
    final validacion = await validarFotoReporte(ruta);
    if (!validacion.valida) {
      throw ImagenInvalidaException(
        validacion.error ?? 'El archivo no es una imagen válida.',
      );
    }
    await destino.parent.create(recursive: true);
    await File(ruta).copy(destino.path);
  }

  @override
  Future<bool> subirCopiaLocal({
    required String uid,
    required String reporteId,
  }) async =>
      false;

  @override
  Future<void> borrar({required String uid, required String reporteId}) async {
    final archivo = await _archivo(uid, reporteId);
    if (await archivo.exists()) await archivo.delete();
  }

  @override
  Future<bool> existe({required String uid, required String reporteId}) async =>
      (await _archivo(uid, reporteId)).exists();

  @override
  Future<Uint8List?> leer({
    required String uid,
    required String reporteId,
  }) async {
    final archivo = await _archivo(uid, reporteId);
    if (!await archivo.exists()) return null;
    return archivo.readAsBytes();
  }
}
