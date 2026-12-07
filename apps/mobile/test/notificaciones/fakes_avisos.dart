import 'dart:async';

import 'package:cazaofertas/ajustes/servicio_permisos.dart';
import 'package:cazaofertas/notificaciones/servicio_avisos_push.dart';
import 'package:cazaofertas/notificaciones/servicio_notificaciones.dart';

import '../ajustes/ayudas_falsas.dart';

/// FCM falso: nada sale a la red.
class MensajeriaFalsa implements MensajeriaPush {
  MensajeriaFalsa({this.token = tokenDePrueba, this.inicial});

  static const tokenDePrueba = 'token-fcm-de-prueba-0123456789abcdef';

  String? token;
  AvisoPush? inicial;
  int tokensPedidos = 0;
  int tokensBorrados = 0;
  bool fallarAlBorrar = false;
  final renovados = StreamController<String>.broadcast();
  final primerPlano = StreamController<AvisoPush>.broadcast();
  final tocados = StreamController<AvisoPush>.broadcast();

  @override
  Future<String?> obtenerToken() async {
    tokensPedidos++;
    return token;
  }

  @override
  Stream<String> get tokenRenovado => renovados.stream;

  @override
  Stream<AvisoPush> get enPrimerPlano => primerPlano.stream;

  @override
  Stream<AvisoPush> get abiertos => tocados.stream;

  @override
  Future<AvisoPush?> avisoInicial() async => inicial;

  @override
  Future<void> borrarToken() async {
    tokensBorrados++;
    if (fallarAlBorrar) throw StateError('sin red');
  }
}

class RegistroDispositivosFalso implements RegistroDispositivos {
  final dispositivos = <String, Map<String, String>>{};
  bool fallarAlBorrar = false;
  int borrados = 0;

  @override
  Future<void> guardar(
    String uid, {
    required String token,
    required String plataforma,
    required String actualizado,
  }) async {
    dispositivos[uid] = {
      'token': token,
      'plataforma': plataforma,
      'actualizado': actualizado,
    };
  }

  @override
  Future<void> borrar(String uid) async {
    borrados++;
    if (fallarAlBorrar) throw StateError('sin red');
    dispositivos.remove(uid);
  }
}

class MostradorFalso implements MostradorAvisos {
  int canalesPreparados = 0;
  final mostrados = <(String, String)>[];

  @override
  Future<void> prepararCanalAvisos() async => canalesPreparados++;

  @override
  Future<void> mostrarAvisoPrecio({
    required String titulo,
    required String cuerpo,
  }) async =>
      mostrados.add((titulo, cuerpo));
}

class PreferenciasAvisosFalsas implements PreferenciasAvisos {
  PreferenciasAvisosFalsas({this.desactivados = false});

  bool desactivados;

  @override
  Future<bool> leerDesactivados() async => desactivados;

  @override
  Future<void> guardarDesactivados(bool valor) async => desactivados = valor;
}

/// Servicio con todos sus dobles a la mano.
class AvisosDePrueba {
  AvisosDePrueba({
    EstadoPermisoNotificaciones permiso = EstadoPermisoNotificaciones.concedido,
    EstadoPermisoNotificaciones alSolicitar =
        EstadoPermisoNotificaciones.concedido,
    bool desactivados = false,
    AvisoPush? inicial,
  })  : mensajeria = MensajeriaFalsa(inicial: inicial),
        permisos = PermisosFalsos(estado: permiso, alSolicitar: alSolicitar),
        preferencias = PreferenciasAvisosFalsas(desactivados: desactivados) {
    servicio = ServicioAvisosPush(
      mensajeria: mensajeria,
      registro: registro,
      permisos: permisos,
      mostrador: mostrador,
      preferencias: preferencias,
      plataforma: 'android',
      reloj: () => DateTime.utc(2026, 12, 7, 12),
    );
  }

  final MensajeriaFalsa mensajeria;
  final registro = RegistroDispositivosFalso();
  final PermisosFalsos permisos;
  final mostrador = MostradorFalso();
  final PreferenciasAvisosFalsas preferencias;
  late final ServicioAvisosPush servicio;
}
