import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/lectura_tolerante.dart';
import 'oferta_nube.dart';
import 'repositorio_ofertas_nube.dart';

class FirestoreOfertasRepository implements RepositorioOfertasNube {
  FirestoreOfertasRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ofertas =>
      _firestore.collection('ofertas');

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
        return leerDocumentos(
          consulta.docs.map((doc) => (id: doc.id, datos: doc.data())),
          OfertaNube.desdeMapa,
          coleccion: 'ofertas',
        );
      });

  /// Las reglas permiten al dueño leer su propio `editores/{uid}`. Ante
  /// cualquier fallo se responde `false`: es mejor ocultar el formulario que
  /// mostrar uno que siempre falla.
  @override
  Future<bool> esEditor(String uid) async {
    try {
      final doc = await _firestore.collection('editores').doc(uid).get();
      return doc.exists && doc.data()?['activo'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<OfertaNube> crear(OfertaNube oferta) => _intentar(() async {
        final referencia = await _ofertas.add(oferta.aMapa());
        return _aOferta(await referencia.get());
      });
}
