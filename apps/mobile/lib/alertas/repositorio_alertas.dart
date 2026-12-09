import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/lectura_tolerante.dart';
import 'alerta_guardada.dart';

abstract interface class RepositorioAlertas {
  Future<List<AlertaGuardada>> listar(String uid);
  Future<void> crear(AlertaGuardada alerta);
  Future<void> actualizar(AlertaGuardada alerta);
  Future<void> borrar(String id);
}

class FirestoreAlertasRepository implements RepositorioAlertas {
  FirestoreAlertasRepository({FirebaseFirestore? firestore})
      : _alertas = (firestore ?? FirebaseFirestore.instance).collection(
          'alertas',
        );

  final CollectionReference<Map<String, dynamic>> _alertas;

  @override
  Future<List<AlertaGuardada>> listar(String uid) async {
    // Sin orderBy en Firestore: la combinación where+orderBy exige un índice
    // compuesto. Se ordena en cliente para que funcione sin desplegar índices.
    final snapshot = await _alertas.where('uid', isEqualTo: uid).get();
    final alertas = [
      ...leerDocumentos(
        snapshot.docs.map((doc) => (id: doc.id, datos: doc.data())),
        AlertaGuardada.desdeMapa,
        coleccion: 'alertas',
      ),
    ]..sort((a, b) => b.creado.compareTo(a.creado));
    return List.unmodifiable(alertas);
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

class RepositorioAlertasMemoria implements RepositorioAlertas {
  RepositorioAlertasMemoria({List<AlertaGuardada> iniciales = const []})
      : _datos = List.of(iniciales);

  final List<AlertaGuardada> _datos;

  @override
  Future<List<AlertaGuardada>> listar(String uid) async {
    final lista = _datos.where((a) => a.uid == uid).toList()
      ..sort((a, b) => b.creado.compareTo(a.creado));
    return List.unmodifiable(lista);
  }

  @override
  Future<void> crear(AlertaGuardada alerta) async {
    final indice = _datos.indexWhere((a) => a.id == alerta.id);
    if (indice >= 0) {
      _datos[indice] = alerta;
    } else {
      _datos.add(alerta);
    }
  }

  @override
  Future<void> actualizar(AlertaGuardada alerta) async {
    final indice = _datos.indexWhere((a) => a.id == alerta.id);
    if (indice >= 0) {
      _datos[indice] = alerta;
    }
  }

  @override
  Future<void> borrar(String id) async {
    _datos.removeWhere((a) => a.id == id);
  }
}
