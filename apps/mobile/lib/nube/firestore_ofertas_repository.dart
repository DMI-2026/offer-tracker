import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'oferta_nube.dart';
import 'repositorio_ofertas_nube.dart';

class FirestoreOfertasRepository implements RepositorioOfertasNube {
  FirestoreOfertasRepository({FirebaseFirestore? firestore})
      : _ofertas = (firestore ?? FirebaseFirestore.instance).collection(
          'ofertas',
        );

  final CollectionReference<Map<String, dynamic>> _ofertas;

  Future<T> _intentar<T>(Future<T> Function() accion) async {
    try {
      return await accion();
    } on FirebaseException catch (error) {
      throw nubeFailureDesde(error.code);
    }
  }

  OfertaNube _aOferta(DocumentSnapshot<Map<String, dynamic>> documento) =>
      OfertaNube.desdeMapa(
        documento.id,
        documento.data() ?? <String, dynamic>{},
      );

  @override
  Future<List<OfertaNube>> listar() => _intentar(() async {
        final consulta = await _ofertas.orderBy('producto').get();
        final validas = <OfertaNube>[];
        for (final documento in consulta.docs) {
          try {
            validas.add(_aOferta(documento));
          } catch (error) {
            debugPrint('Oferta ignorada por datos inválidos: ${documento.id}');
          }
        }
        return List.unmodifiable(validas);
      });

  @override
  Future<OfertaNube> crear(OfertaNube oferta) => _intentar(() async {
        final referencia = await _ofertas.add(oferta.aMapa());
        return _aOferta(await referencia.get());
      });
}
