import 'package:cloud_firestore/cloud_firestore.dart';

import 'oferta_nube.dart';
import 'repositorio_ofertas_nube.dart';

class FirestoreOfertasRepository implements RepositorioOfertasNube {
  FirestoreOfertasRepository({FirebaseFirestore? firestore})
      : _ofertas =
            (firestore ?? FirebaseFirestore.instance).collection('ofertas');

  final CollectionReference<Map<String, dynamic>> _ofertas;

  Future<T> _intentar<T>(Future<T> Function() accion) async {
    try {
      return await accion();
    } on FirebaseException catch (error) {
      throw nubeFailureDesde(error.code);
    }
  }

  OfertaNube _aOferta(DocumentSnapshot<Map<String, dynamic>> documento) =>
      OfertaNube.desdeMapa(documento.id, documento.data()!);

  @override
  Future<List<OfertaNube>> listar() => _intentar(() async {
        final consulta = await _ofertas.orderBy('producto').get();
        return consulta.docs.map(_aOferta).toList(growable: false);
      });

  @override
  Future<OfertaNube> crear(OfertaNube oferta) => _intentar(() async {
        final referencia = await _ofertas.add(oferta.aMapa());
        return _aOferta(await referencia.get());
      });
}
