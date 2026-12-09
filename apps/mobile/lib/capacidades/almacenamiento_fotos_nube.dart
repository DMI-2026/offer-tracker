import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/registro.dart';
import '../core/validacion.dart';
import '../core/validacion_imagen.dart';
import 'servicio_foto.dart';

/// D-17: la foto reducida de un reporte vive en Firestore, en
/// `fotos/{reporteId}`, con exactamente cuatro campos: `uid`, `datos` (base64
/// del JPEG, sin prefijo `data:`), `tipo` (`image/jpeg`) y `creado` (ISO UTC).
/// Las reglas solo dejan leerla, cambiarla o borrarla a su dueño. No se usa
/// Firebase Storage.
class AlmacenamientoFotosFirestore implements ServicioAlmacenamientoFotos {
  AlmacenamientoFotosFirestore({FirebaseFirestore? firestore})
      : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  DocumentReference<Map<String, dynamic>> _documento(String reporteId) =>
      (_firestore ?? FirebaseFirestore.instance)
          .collection('fotos')
          .doc(reporteId);

  @override
  Future<void> guardar({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    final validacion = await validarFotoReporte(ruta);
    if (!validacion.valida) {
      throw ImagenInvalidaException(
        validacion.error ?? 'El archivo no es una imagen válida.',
      );
    }
    await subirBytes(
      uid: uid,
      reporteId: reporteId,
      bytes: await File(ruta).readAsBytes(),
    );
  }

  /// Escribe `fotos/{reporteId}`. Revisa de nuevo el tipo y el tope sobre los
  /// bytes que se van a subir.
  Future<void> subirBytes({
    required String uid,
    required String reporteId,
    required List<int> bytes,
  }) async {
    if (detectarTipoImagen(bytes) != TipoImagen.jpeg) {
      throw const ImagenInvalidaException(
        'La foto debe ser JPEG; toma una con la cámara o elige otra.',
      );
    }
    if (bytes.length > LimitesApp.fotoMaxBytes) {
      throw const ImagenInvalidaException(mensajeFotoPesada);
    }
    await _documento(reporteId).set({
      'uid': uid,
      'datos': base64Encode(bytes),
      'tipo': TipoImagen.jpeg.mimeType,
      'creado': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> borrar({required String uid, required String reporteId}) =>
      _documento(reporteId).delete();

  @override
  Future<bool> existe({required String uid, required String reporteId}) async =>
      (await _documento(reporteId).get()).exists;

  @override
  Future<Uint8List?> leer({
    required String uid,
    required String reporteId,
  }) async {
    final documento = await _documento(reporteId).get();
    final datos = documento.data()?['datos'];
    if (datos is! String) return null;
    return base64Decode(datos);
  }

  /// La copia local de reportes antiguos no es de este servicio.
  @override
  Future<bool> subirCopiaLocal({
    required String uid,
    required String reporteId,
  }) async =>
      false;
}

/// D-17: nube + copia local. Guardar sube a Firestore y deja una copia en el
/// teléfono para «Ver foto» sin red; leer usa la copia o, si no está (otro
/// teléfono, reinstalación), descarga la foto de Firestore; borrar quita las
/// dos.
class AlmacenamientoFotosCombinado implements ServicioAlmacenamientoFotos {
  AlmacenamientoFotosCombinado({
    required AlmacenamientoFotosFirestore nube,
    required ServicioAlmacenamientoFotos local,
  })  : _nube = nube,
        _local = local;

  final AlmacenamientoFotosFirestore _nube;
  final ServicioAlmacenamientoFotos _local;

  @override
  Future<void> guardar({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    await _nube.guardar(uid: uid, reporteId: reporteId, ruta: ruta);
    // La copia local es solo un caché: si falla, la foto ya está en la nube.
    try {
      await _local.guardar(uid: uid, reporteId: reporteId, ruta: ruta);
    } catch (error) {
      registrarFallo('No se pudo guardar la copia local de la foto', error);
    }
  }

  /// Borra primero la copia local y luego el documento de la nube; si la nube
  /// falla, el error sube para que quien llama decida (el reporte igual se
  /// borra).
  @override
  Future<void> borrar({required String uid, required String reporteId}) async {
    try {
      await _local.borrar(uid: uid, reporteId: reporteId);
    } catch (error) {
      registrarFallo('No se pudo borrar la copia local de la foto', error);
    }
    await _nube.borrar(uid: uid, reporteId: reporteId);
  }

  @override
  Future<bool> existe({required String uid, required String reporteId}) =>
      _local.existe(uid: uid, reporteId: reporteId);

  @override
  Future<Uint8List?> leer({
    required String uid,
    required String reporteId,
  }) async {
    try {
      final copia = await _local.leer(uid: uid, reporteId: reporteId);
      if (copia != null) return copia;
    } catch (error) {
      registrarFallo('No se pudo leer la copia local de la foto', error);
    }
    return _nube.leer(uid: uid, reporteId: reporteId);
  }

  @override
  Future<bool> subirCopiaLocal({
    required String uid,
    required String reporteId,
  }) async {
    final copia = await _local.leer(uid: uid, reporteId: reporteId);
    if (copia == null) return false;
    await _nube.subirBytes(uid: uid, reporteId: reporteId, bytes: copia);
    return true;
  }
}
