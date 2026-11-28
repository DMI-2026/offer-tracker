import 'package:cloud_firestore/cloud_firestore.dart';

import 'alerta_guardada.dart';

abstract interface class RepositorioAlertas {
  Future<List<AlertaGuardada>> listar(String uid);
  Future<void> crear(AlertaGuardada alerta);
  Future<void> actualizar(AlertaGuardada alerta);
  Future<void> borrar(String id);
}

class FirestoreAlertasRepository implements RepositorioAlertas {
  FirestoreAlertasRepository({FirebaseFirestore? firestore})
      : _alertas =
            (firestore ?? FirebaseFirestore.instance).collection('alertas');

  final CollectionReference<Map<String, dynamic>> _alertas;

  @override
  Future<List<AlertaGuardada>> listar(String uid) async {
    final snapshot = await _alertas
        .where('uid', isEqualTo: uid)
        .orderBy('creado', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => AlertaGuardada.desdeMapa(doc.id, doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> crear(AlertaGuardada alerta) =>
      _alertas.doc(alerta.id).set(alerta.aMapa());

  @override
  Future<void> actualizar(AlertaGuardada alerta) =>
      _alertas.doc(alerta.id).update(alerta.aMapa());

  @override
  Future<void> borrar(String id) => _alertas.doc(id).delete();
}
