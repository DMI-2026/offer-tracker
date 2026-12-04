import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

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
    final reportes = <Reporte>[];
    for (final doc in snapshot.docs) {
      try {
        reportes.add(Reporte.desdeMapa(doc.id, doc.data()));
      } catch (error) {
        debugPrint('Reporte ignorado por datos inválidos: ${doc.id}');
      }
    }
    reportes.sort((a, b) => b.creado.compareTo(a.creado));
    return List.unmodifiable(reportes);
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
