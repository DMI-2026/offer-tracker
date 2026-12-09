import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/lectura_tolerante.dart';
import 'reporte.dart';

abstract interface class RepositorioReportes {
  Future<List<Reporte>> listar(String uid);
  Future<void> crear(Reporte reporte);
  Future<void> actualizar(Reporte reporte);
  Future<void> borrar(String id);
}

class FirestoreReportesRepository implements RepositorioReportes {
  FirestoreReportesRepository({FirebaseFirestore? firestore})
      : _reportes = (firestore ?? FirebaseFirestore.instance).collection(
          'reportes',
        );

  final CollectionReference<Map<String, dynamic>> _reportes;

  @override
  Future<List<Reporte>> listar(String uid) async {
    // where+orderBy exigiría un índice compuesto; se ordena en cliente.
    final snapshot = await _reportes.where('uid', isEqualTo: uid).get();
    final reportes = [
      ...leerDocumentos(
        snapshot.docs.map((doc) => (id: doc.id, datos: doc.data())),
        Reporte.desdeMapa,
        coleccion: 'reportes',
      ),
    ]..sort((a, b) => b.creado.compareTo(a.creado));
    return List.unmodifiable(reportes);
  }

  @override
  Future<void> crear(Reporte reporte) =>
      _reportes.doc(reporte.id).set(reporte.aMapa());

  /// D-13: un reporte creado antes de quitar `foto_url` lo trae; se borra al
  /// editarlo porque las reglas siguen sin aceptar ese campo. La foto va en
  /// `fotos/{id}` y el reporte solo lleva `con_foto` (D-17).
  @override
  Future<void> actualizar(Reporte reporte) => _reportes.doc(reporte.id).update({
        ...reporte.aMapa(),
        'foto_url': FieldValue.delete(),
      });

  @override
  Future<void> borrar(String id) => _reportes.doc(id).delete();
}
