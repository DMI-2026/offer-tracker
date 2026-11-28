import 'package:cloud_firestore/cloud_firestore.dart';

import 'reporte.dart';

abstract interface class RepositorioReportes {
  Future<List<Reporte>> listar(String uid);
  Future<void> crear(Reporte reporte);
  Future<void> actualizar(Reporte reporte);
  Future<void> borrar(String id);
}

class FirestoreReportesRepository implements RepositorioReportes {
  FirestoreReportesRepository({FirebaseFirestore? firestore})
      : _reportes =
            (firestore ?? FirebaseFirestore.instance).collection('reportes');

  final CollectionReference<Map<String, dynamic>> _reportes;

  @override
  Future<List<Reporte>> listar(String uid) async {
    final snapshot = await _reportes
        .where('uid', isEqualTo: uid)
        .orderBy('creado', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => Reporte.desdeMapa(doc.id, doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> crear(Reporte reporte) =>
      _reportes.doc(reporte.id).set(reporte.aMapa());

  @override
  Future<void> actualizar(Reporte reporte) =>
      _reportes.doc(reporte.id).update(reporte.aMapa());

  @override
  Future<void> borrar(String id) => _reportes.doc(id).delete();
}
