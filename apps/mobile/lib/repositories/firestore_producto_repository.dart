import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/http_failure.dart';
import '../models/producto.dart';
import 'producto_repository.dart';

/// Traduce el código de error de Firestore a los fallos de la aplicación.
HttpFailure httpFailureDesde(String codigo) => switch (codigo) {
      'permission-denied' => const ClientFailure(403),
      'unavailable' || 'deadline-exceeded' => const ConnectionFailure(),
      _ => UnknownFailure('Firestore: $codigo'),
    };

/// Catálogo de productos en Cloud Firestore (colección `productos`).
class FirestoreProductoRepository implements ProductoRepository {
  final CollectionReference<Map<String, dynamic>> _productos;

  FirestoreProductoRepository({FirebaseFirestore? firestore})
      : _productos = (firestore ?? FirebaseFirestore.instance).collection(
          'productos',
        );

  Producto _aProducto(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Producto.fromJson({...?doc.data(), 'id': doc.id});

  Future<T> _intentar<T>(Future<T> Function() accion) async {
    try {
      return await accion();
    } on FirebaseException catch (e) {
      throw httpFailureDesde(e.code);
    }
  }

  @override
  Future<List<Producto>> listar() => _intentar(() async {
        final consulta = await _productos.orderBy('nombre').get();
        return consulta.docs.map(_aProducto).toList(growable: false);
      });

  @override
  Future<Producto> crear({
    required String nombre,
    required int precioCentavos,
    bool disponible = true,
    String descripcion = '',
    TipoProducto tipo = TipoProducto.electronica,
  }) =>
      _intentar(() async {
        final nuevo = Producto(
          id: '',
          nombre: nombre,
          precioCentavos: precioCentavos,
          disponible: disponible,
          descripcion: descripcion,
          tipo: tipo,
        );
        final ref = await _productos.add(nuevo.toJson());
        return _aProducto(await ref.get());
      });

  @override
  Future<Producto> actualizar(
    String id, {
    String? nombre,
    int? precioCentavos,
    bool? disponible,
    String? descripcion,
    TipoProducto? tipo,
  }) =>
      _intentar(() async {
        final data = <String, dynamic>{};
        if (nombre != null) data['nombre'] = nombre;
        if (precioCentavos != null) data['precio_centavos'] = precioCentavos;
        if (disponible != null) data['disponible'] = disponible;
        if (descripcion != null) data['descripcion'] = descripcion;
        if (tipo != null) data['tipo'] = tipo.json;

        await _productos.doc(id).update(data);
        return _aProducto(await _productos.doc(id).get());
      });

  /// Baja lógica: nunca se borra el documento de Firestore.
  @override
  Future<Producto> darDeBaja(String id) => actualizar(id, disponible: false);
}
