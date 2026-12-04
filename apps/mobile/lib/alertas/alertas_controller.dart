import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'alerta_guardada.dart';
import 'repositorio_alertas.dart';

class AlertasController extends ChangeNotifier {
  AlertasController({required this.repositorio, required this.uid});

  final RepositorioAlertas repositorio;
  final String uid;
  final Uuid _uuid = const Uuid();

  List<AlertaGuardada> _alertas = const [];
  bool _cargando = false;
  String? _error;
  bool _disposed = false;

  List<AlertaGuardada> get alertas => _alertas;
  bool get cargando => _cargando;
  String? get error => _error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notificar() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  static String validar({required String termino, required String precio}) {
    if (termino.trim().length < 2) {
      return 'Escribe el producto o término (mínimo 2 letras).';
    }
    final centavos = int.tryParse(precio.trim());
    if (centavos == null || centavos <= 0) {
      return 'Escribe un precio objetivo entero y positivo.';
    }
    return '';
  }

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _alertas = await repositorio.listar(uid);
    } catch (error) {
      debugPrint('Firestore alertas: $error');
      _error = 'No se pudieron cargar tus alertas.';
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  Future<bool> crear({
    required String termino,
    required int objetivoCentavos,
  }) async {
    try {
      await repositorio.crear(
        AlertaGuardada(
          id: _uuid.v4(),
          uid: uid,
          termino: termino.trim(),
          objetivoCentavos: objetivoCentavos,
          activa: true,
          creado: DateTime.now().toIso8601String(),
        ),
      );
      await cargar();
      return true;
    } catch (_) {
      _error = 'No se pudo guardar la alerta.';
      _notificar();
      return false;
    }
  }

  Future<bool> actualizar(AlertaGuardada alerta) async {
    try {
      await repositorio.actualizar(alerta);
      await cargar();
      return true;
    } catch (_) {
      _error = 'No se pudo actualizar la alerta.';
      _notificar();
      return false;
    }
  }

  Future<bool> borrar(String id) async {
    try {
      await repositorio.borrar(id);
      await cargar();
      return true;
    } catch (_) {
      _error = 'No se pudo borrar la alerta.';
      _notificar();
      return false;
    }
  }
}
