import 'package:flutter/foundation.dart';

import '../core/validacion.dart';
import '../nube/repositorio_ofertas_nube.dart';
import 'alerta_guardada.dart';
import 'repositorio_alertas.dart';

class AlertasController extends ChangeNotifier {
  AlertasController({
    required this.repositorio,
    required this.uid,
    this.correoVerificado = true,
  });

  final RepositorioAlertas repositorio;
  final String uid;

  /// Las reglas de Firestore exigen correo verificado para crear o editar
  /// alertas. La página lo actualiza cuando cambia la sesión.
  bool correoVerificado;

  /// Igual que el tope de la API. Las reglas solo aceptan IDs {uid}_0 a
  /// {uid}_49 (no pueden contar documentos).
  static const maxAlertas = 50;

  static const mensajeSinVerificar = 'Verifica tu correo para guardar '
      'alertas. Puedes reenviar el enlace desde Reportes.';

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
    final error = Validadores.producto(termino) ??
        (Validadores.precioDesdeTexto(precio) == null
            ? Validadores.mensajePrecioTexto
            : null);
    return error ?? '';
  }

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _alertas = await repositorio.listar(uid);
    } catch (error) {
      _error = _mensaje(error, 'cargar');
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  Future<bool> crear({
    required String termino,
    required int objetivoCentavos,
  }) async {
    final invalido = Validadores.producto(termino) ??
        Validadores.precioCentavos(objetivoCentavos);
    if (invalido != null) {
      _error = invalido;
      _notificar();
      return false;
    }
    if (!correoVerificado) {
      _error = mensajeSinVerificar;
      _notificar();
      return false;
    }
    try {
      final ocupadas =
          (await repositorio.listar(uid)).map((alerta) => alerta.id).toSet();
      final libre = _primeraRanuraLibre(ocupadas);
      if (libre == null) {
        _error = 'Llegaste al máximo de $maxAlertas alertas. Borra alguna '
            'para crear otra.';
        _notificar();
        return false;
      }
      await repositorio.crear(
        AlertaGuardada(
          id: libre,
          uid: uid,
          termino: termino.trim(),
          objetivoCentavos: objetivoCentavos,
          activa: true,
          creado: DateTime.now().toIso8601String(),
        ),
      );
      await cargar();
      return true;
    } catch (error) {
      _error = _mensaje(error, 'guardar');
      _notificar();
      return false;
    }
  }

  String? _primeraRanuraLibre(Set<String> ocupadas) {
    for (var n = 0; n < maxAlertas; n++) {
      final id = '${uid}_$n';
      if (!ocupadas.contains(id)) return id;
    }
    return null;
  }

  Future<bool> actualizar(AlertaGuardada alerta) async {
    if (!correoVerificado) {
      _error = mensajeSinVerificar;
      _notificar();
      return false;
    }
    try {
      await repositorio.actualizar(alerta);
      await cargar();
      return true;
    } catch (error) {
      _error = _mensaje(error, 'actualizar');
      _notificar();
      return false;
    }
  }

  Future<bool> borrar(String id) async {
    try {
      await repositorio.borrar(id);
      await cargar();
      return true;
    } catch (error) {
      _error = _mensaje(error, 'borrar');
      _notificar();
      return false;
    }
  }

  String _mensaje(Object error, String accion) {
    final falla = error is NubeFailure ? error : nubeFailureDesde('$error');
    return switch (falla) {
      PermisoNube() => 'No tienes permiso para $accion esta alerta.',
      ConexionNube() => 'Sin conexión: no se pudo $accion. Revisa tu red.',
      NubeDesconocida() => accion == 'cargar'
          ? 'No se pudieron cargar tus alertas.'
          : 'No se pudo $accion la alerta. Inténtalo de nuevo.',
    };
  }
}
