import 'package:flutter/foundation.dart';

import '../core/registro.dart';
import '../notificaciones/servicio_notificaciones.dart';
import 'preferencias_ajustes.dart';
import 'servicio_permisos.dart';

enum ResultadoRecordatorio {
  activado,
  desactivado,
  permisoDenegado,
  permisoDenegadoPermanentemente,
  error,
}

/// Estado de la pantalla de Ajustes. La vista solo dibuja; las reglas viven aquí.
class AjustesController extends ChangeNotifier {
  AjustesController({
    required this.notificaciones,
    required this.permisos,
    required this.preferencias,
  });

  final ServicioNotificaciones notificaciones;
  final ServicioPermisos permisos;
  final PreferenciasAjustes preferencias;

  bool _recordatorioActivo = false;
  bool _cargando = true;
  bool _cargado = false;
  EstadoPermisoNotificaciones _estadoPermiso =
      EstadoPermisoNotificaciones.denegado;

  bool get recordatorioActivo => _recordatorioActivo;
  bool get cargando => _cargando;
  bool get cargado => _cargado;
  EstadoPermisoNotificaciones get estadoPermiso => _estadoPermiso;

  Future<void> cargar() async {
    if (_cargado) return;
    _cargando = true;
    notifyListeners();
    try {
      final guardado = await preferencias.leerRecordatorioActivo();
      _estadoPermiso = await permisos.estadoNotificaciones();
      _recordatorioActivo =
          guardado && _estadoPermiso == EstadoPermisoNotificaciones.concedido;
      if (guardado && !_recordatorioActivo) {
        await preferencias.guardarRecordatorioActivo(false);
        await notificaciones.cancelarRecordatorios();
      }
    } catch (error) {
      registrarFallo('No se pudieron cargar los ajustes', error);
      _recordatorioActivo = false;
    } finally {
      _cargando = false;
      _cargado = true;
      notifyListeners();
    }
  }

  Future<ResultadoRecordatorio> cambiarRecordatorio(bool activo) async {
    if (!activo) {
      _recordatorioActivo = false;
      await preferencias.guardarRecordatorioActivo(false);
      await notificaciones.cancelarRecordatorios();
      notifyListeners();
      return ResultadoRecordatorio.desactivado;
    }

    _cargando = true;
    notifyListeners();
    try {
      var estado = await permisos.estadoNotificaciones();
      if (estado != EstadoPermisoNotificaciones.concedido) {
        estado = await permisos.solicitarNotificaciones();
      }
      _estadoPermiso = estado;
      if (estado == EstadoPermisoNotificaciones.denegadoPermanentemente) {
        return ResultadoRecordatorio.permisoDenegadoPermanentemente;
      }
      if (estado != EstadoPermisoNotificaciones.concedido) {
        return ResultadoRecordatorio.permisoDenegado;
      }
      _recordatorioActivo = true;
      await preferencias.guardarRecordatorioActivo(true);
      try {
        await notificaciones.programarRecordatorioDiario(
          titulo: 'Recordatorio de Cazaofertas',
          cuerpo: 'Recordatorio diario: entra y revisa las ofertas del día.',
          hora: 9,
          minuto: 0,
        );
      } catch (error) {
        registrarFallo('No se pudo programar el recordatorio', error);
        _recordatorioActivo = false;
        await preferencias.guardarRecordatorioActivo(false);
        return ResultadoRecordatorio.error;
      }
      return ResultadoRecordatorio.activado;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> enviarRecordatorioPrueba() async {
    if (!_recordatorioActivo ||
        _estadoPermiso != EstadoPermisoNotificaciones.concedido) {
      return false;
    }
    try {
      await notificaciones.programarRecordatorio(
        titulo: 'Recordatorio de Cazaofertas',
        cuerpo: 'Así se ve el recordatorio diario. Este es un recordatorio de '
            'prueba; los avisos de precio de tus alertas llegan aparte.',
        demora: const Duration(seconds: 5),
      );
      return true;
    } catch (error) {
      registrarFallo('No se pudo enviar el recordatorio de prueba', error);
      return false;
    }
  }

  Future<void> abrirAjustesDelSistema() => permisos.abrirAjustesDelSistema();
}
