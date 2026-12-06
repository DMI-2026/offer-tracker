import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/lectura_tolerante.dart';
import 'favorito_guardado.dart';

abstract interface class RepositorioFavoritos {
  Future<List<FavoritoGuardado>> listar(String uid);
  Future<void> guardar(FavoritoGuardado favorito);
  Future<void> eliminar(String id);
}

class FirestoreFavoritosRepository implements RepositorioFavoritos {
  FirestoreFavoritosRepository({FirebaseFirestore? firestore})
      : _favoritos = (firestore ?? FirebaseFirestore.instance).collection(
          'favoritos',
        );

  final CollectionReference<Map<String, dynamic>> _favoritos;

  @override
  Future<List<FavoritoGuardado>> listar(String uid) async {
    final snapshot = await _favoritos.where('uid', isEqualTo: uid).get();
    final lista = [
      ...leerDocumentos(
        snapshot.docs.map((doc) => (id: doc.id, datos: doc.data())),
        FavoritoGuardado.desdeMapa,
        coleccion: 'favoritos',
      ),
    ]..sort((a, b) => b.creado.compareTo(a.creado));
    return List.unmodifiable(lista);
  }

  @override
  Future<void> guardar(FavoritoGuardado favorito) =>
      _favoritos.doc(favorito.id).set(favorito.aMapa());

  @override
  Future<void> eliminar(String id) => _favoritos.doc(id).delete();
}

class RepositorioFavoritosMemoria implements RepositorioFavoritos {
  RepositorioFavoritosMemoria({List<FavoritoGuardado> iniciales = const []})
      : _datos = List.of(iniciales);

  final List<FavoritoGuardado> _datos;

  @override
  Future<List<FavoritoGuardado>> listar(String uid) async {
    final lista = _datos.where((f) => f.uid == uid).toList()
      ..sort((a, b) => b.creado.compareTo(a.creado));
    return List.unmodifiable(lista);
  }

  @override
  Future<void> guardar(FavoritoGuardado favorito) async {
    final indice = _datos.indexWhere((f) => f.id == favorito.id);
    if (indice >= 0) {
      _datos[indice] = favorito;
    } else {
      _datos.add(favorito);
    }
  }

  @override
  Future<void> eliminar(String id) async {
    _datos.removeWhere((f) => f.id == id);
  }
}
