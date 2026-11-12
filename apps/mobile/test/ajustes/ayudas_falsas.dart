import 'package:cazaofertas/ajustes/preferencias_ajustes.dart';
import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:cazaofertas/notificaciones/servicio_notificaciones.dart';

class NotificacionesFalsas implements ServicioNotificaciones {
  int programados = 0;
  int diariosProgramados = 0;
  int cancelados = 0;
  Duration? ultimaDemora;
  String? ultimoTitulo;
  int? horaDiaria;
  int? minutoDiario;
  bool fallarAlProgramarDiario = false;

  @override
  Future<void> inicializar() async {}

  @override
  Future<void> programarRecordatorio({
    required String titulo,
    required String cuerpo,
    required Duration demora,
  }) async {
    programados++;
    ultimoTitulo = titulo;
    ultimaDemora = demora;
  }

  @override
  Future<void> programarRecordatorioDiario({
    required String titulo,
    required String cuerpo,
    required int hora,
    required int minuto,
  }) async {
    if (fallarAlProgramarDiario) {
      throw Exception('Sin canal de notificaciones');
    }
    diariosProgramados++;
    ultimoTitulo = titulo;
    horaDiaria = hora;
    minutoDiario = minuto;
  }

  @override
  Future<void> cancelarRecordatorios() async {
    cancelados++;
  }
}

class PermisosFalsos implements ServicioPermisos {
  PermisosFalsos({
    this.estado = EstadoPermisoNotificaciones.denegado,
    this.alSolicitar = EstadoPermisoNotificaciones.concedido,
  });

  EstadoPermisoNotificaciones estado;
  EstadoPermisoNotificaciones alSolicitar;
  int solicitudes = 0;
  int ajustesAbiertos = 0;

  @override
  Future<EstadoPermisoNotificaciones> estadoNotificaciones() async => estado;

  @override
  Future<EstadoPermisoNotificaciones> solicitarNotificaciones() async {
    solicitudes++;
    estado = alSolicitar;
    return estado;
  }

  @override
  Future<void> abrirAjustesDelSistema() async {
    ajustesAbiertos++;
  }
}

class PreferenciasFalsas implements PreferenciasAjustes {
  PreferenciasFalsas({this.activo = false});

  bool activo;
  int guardados = 0;

  @override
  Future<bool> leerRecordatorioActivo() async => activo;

  @override
  Future<void> guardarRecordatorioActivo(bool valor) async {
    activo = valor;
    guardados++;
  }
}
