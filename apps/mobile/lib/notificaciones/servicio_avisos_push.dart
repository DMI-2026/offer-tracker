import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ajustes/servicio_permisos.dart';
import '../core/registro.dart';
import 'servicio_notificaciones.dart';

/// Aviso de precio recibido por push (FCM). `alertaId` viene en `data.alerta`.
class AvisoPush {
  const AvisoPush({this.titulo, this.cuerpo, this.alertaId});

  final String? titulo;
  final String? cuerpo;
  final String? alertaId;
}

/// Contrato mínimo de FCM para sustituirlo en las pruebas (sin red).
abstract interface class MensajeriaPush {
  Future<String?> obtenerToken();

  Stream<String> get tokenRenovado;

  /// Mensajes que llegan con la app abierta (el sistema no los muestra).
  Stream<AvisoPush> get enPrimerPlano;

  /// Avisos que la persona tocó con la app en segundo plano.
  Stream<AvisoPush> get abiertos;

  /// El aviso que abrió la app si estaba cerrada.
  Future<AvisoPush?> avisoInicial();

  Future<void> borrarToken();
}

/// `dispositivos/{uid}` = {token, plataforma, actualizado} (M-10, C-22).
abstract interface class RegistroDispositivos {
  Future<void> guardar(
    String uid, {
    required String token,
    required String plataforma,
    required String actualizado,
  });

  Future<void> borrar(String uid);
}

/// Si la persona apagó los avisos en Ajustes (se respeta al volver a abrir).
abstract interface class PreferenciasAvisos {
  Future<bool> leerDesactivados();

  Future<void> guardarDesactivados(bool desactivados);
}

class MensajeriaFirebase implements MensajeriaPush {
  MensajeriaFirebase({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  static AvisoPush _aviso(RemoteMessage mensaje) {
    final alerta = mensaje.data['alerta'];
    return AvisoPush(
      titulo: mensaje.notification?.title,
      cuerpo: mensaje.notification?.body,
      alertaId: alerta is String ? alerta : null,
    );
  }

  @override
  Future<String?> obtenerToken() => _messaging.getToken();

  @override
  Stream<String> get tokenRenovado => _messaging.onTokenRefresh;

  @override
  Stream<AvisoPush> get enPrimerPlano =>
      FirebaseMessaging.onMessage.map(_aviso);

  @override
  Stream<AvisoPush> get abiertos =>
      FirebaseMessaging.onMessageOpenedApp.map(_aviso);

  @override
  Future<AvisoPush?> avisoInicial() async {
    final mensaje = await _messaging.getInitialMessage();
    return mensaje == null ? null : _aviso(mensaje);
  }

  @override
  Future<void> borrarToken() => _messaging.deleteToken();
}

class FirestoreRegistroDispositivos implements RegistroDispositivos {
  FirestoreRegistroDispositivos({FirebaseFirestore? firestore})
      : _dispositivos = (firestore ?? FirebaseFirestore.instance).collection(
          'dispositivos',
        );

  final CollectionReference<Map<String, dynamic>> _dispositivos;

  @override
  Future<void> guardar(
    String uid, {
    required String token,
    required String plataforma,
    required String actualizado,
  }) =>
      _dispositivos.doc(uid).set({
        'token': token,
        'plataforma': plataforma,
        'actualizado': actualizado,
      });

  @override
  Future<void> borrar(String uid) => _dispositivos.doc(uid).delete();
}

class PreferenciasAvisosLocales implements PreferenciasAvisos {
  PreferenciasAvisosLocales({SharedPreferencesAsync? preferencias})
      : _preferencias = preferencias ?? SharedPreferencesAsync();

  static const String _clave = 'avisos_precio_desactivados';
  final SharedPreferencesAsync _preferencias;

  @override
  Future<bool> leerDesactivados() async =>
      await _preferencias.getBool(_clave) ?? false;

  @override
  Future<void> guardarDesactivados(bool desactivados) =>
      _preferencias.setBool(_clave, desactivados);
}

/// Avisos push de las alertas de precio (D-05, P3). La API revisa cada 30
/// minutos las ofertas del día y avisa cuando una cuyo título contiene la
/// búsqueda llega al precio objetivo; aquí solo se registra el token del
/// teléfono y se muestran los avisos que llegan con la app abierta.
///
/// Nunca pide el permiso por su cuenta: la pantalla lo explica y lo pide
/// (`pedirAvisosExplicado`) al crear una alerta o desde Ajustes.
class ServicioAvisosPush extends ChangeNotifier {
  ServicioAvisosPush({
    required this.mensajeria,
    required this.registro,
    required this.permisos,
    required this.mostrador,
    required this.preferencias,
    String? plataforma,
    DateTime Function()? reloj,
  })  : plataforma = plataforma ??
            (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android'),
        _reloj = reloj ?? DateTime.now;

  final MensajeriaPush mensajeria;
  final RegistroDispositivos registro;
  final ServicioPermisos permisos;
  final MostradorAvisos mostrador;
  final PreferenciasAvisos preferencias;
  final String plataforma;
  final DateTime Function() _reloj;

  final _abrirAlertas = StreamController<void>.broadcast();
  final _suscripciones = <StreamSubscription<Object?>>[];
  String? _uid;
  bool _activos = false;
  bool _ofrecido = false;
  bool _desactivadosPorUsuario = false;

  /// El token de este teléfono está guardado en la cuenta.
  bool get activos => _activos;

  /// Emite cuando la persona toca un aviso: la app abre la pestaña Alertas.
  Stream<void> get abrirAlertas => _abrirAlertas.stream;

  /// Ofrecer activar los avisos (una vez por sesión) tras crear una alerta,
  /// salvo que la persona los haya apagado en Ajustes.
  bool get debeOfrecer =>
      _uid != null && !_activos && !_ofrecido && !_desactivadosPorUsuario;

  void marcarOfrecido() => _ofrecido = true;

  Future<EstadoPermisoNotificaciones> estadoPermiso() =>
      permisos.estadoNotificaciones();

  Future<EstadoPermisoNotificaciones> solicitarPermiso() =>
      permisos.solicitarNotificaciones();

  Future<void> abrirAjustesDelSistema() => permisos.abrirAjustesDelSistema();

  /// Con sesión iniciada: escucha los avisos y, si el permiso ya está
  /// concedido y no se apagaron en Ajustes, registra el token.
  Future<void> iniciarSesion(String uid) async {
    if (_uid == uid) return;
    _uid = uid;
    _ofrecido = false;
    _escuchar();
    try {
      final inicial = await mensajeria.avisoInicial();
      if (inicial != null) _abrirAlertas.add(null);
    } catch (error) {
      registrarFallo('No se pudo leer el aviso inicial', error);
    }
    try {
      _desactivadosPorUsuario = await preferencias.leerDesactivados();
      if (_desactivadosPorUsuario) return;
      if (await permisos.estadoNotificaciones() !=
          EstadoPermisoNotificaciones.concedido) {
        return;
      }
      await _registrar();
    } catch (error) {
      registrarFallo('No se pudieron preparar los avisos', error);
    }
  }

  /// Tras conceder el permiso: guarda el token. Devuelve si quedaron activos.
  Future<bool> activar() async {
    if (_uid == null) return false;
    try {
      if (await permisos.estadoNotificaciones() !=
          EstadoPermisoNotificaciones.concedido) {
        return false;
      }
      _desactivadosPorUsuario = false;
      await preferencias.guardarDesactivados(false);
      return await _registrar();
    } catch (error) {
      registrarFallo('No se pudieron activar los avisos', error);
      return false;
    }
  }

  /// Apagados desde Ajustes: borra el token de la cuenta y del teléfono.
  Future<void> desactivar() async {
    _desactivadosPorUsuario = true;
    try {
      await preferencias.guardarDesactivados(true);
    } catch (error) {
      registrarFallo('No se pudo guardar la preferencia de avisos', error);
    }
    await _quitarToken();
  }

  /// Antes de cerrar sesión (aún con permiso para borrar el documento).
  Future<void> cerrarSesion() async {
    _cancelarSuscripciones();
    await _quitarToken();
    _uid = null;
  }

  /// Sin esperar a `cancel()`: deja de escuchar de inmediato y el cierre de
  /// sesión no queda colgado de un stream de la plataforma.
  void _cancelarSuscripciones() {
    for (final suscripcion in _suscripciones) {
      unawaited(suscripcion.cancel());
    }
    _suscripciones.clear();
  }

  void _escuchar() {
    if (_suscripciones.isNotEmpty) return;
    _suscripciones
      ..add(mensajeria.tokenRenovado.listen(_guardarToken))
      ..add(mensajeria.enPrimerPlano.listen(_mostrar))
      ..add(mensajeria.abiertos.listen((_) => _abrirAlertas.add(null)));
  }

  Future<void> _mostrar(AvisoPush aviso) async {
    if (!_activos) return;
    try {
      await mostrador.mostrarAvisoPrecio(
        titulo: aviso.titulo ?? 'Cazaofertas',
        cuerpo: aviso.cuerpo ?? 'Una de tus alertas llegó a tu precio.',
      );
    } catch (error) {
      registrarFallo('No se pudo mostrar el aviso', error);
    }
  }

  Future<bool> _registrar() async {
    try {
      await mostrador.prepararCanalAvisos();
    } catch (error) {
      registrarFallo('No se pudo crear el canal de avisos', error);
    }
    final token = await mensajeria.obtenerToken();
    if (token == null) return false;
    return _guardarToken(token);
  }

  Future<bool> _guardarToken(String token) async {
    final uid = _uid;
    // Mismo rango que firestore.rules (C-22).
    if (uid == null || _desactivadosPorUsuario) return false;
    if (token.length < 20 || token.length > 4096) return false;
    try {
      await registro.guardar(
        uid,
        token: token,
        plataforma: plataforma,
        actualizado: _reloj().toUtc().toIso8601String(),
      );
      _cambiarActivos(true);
      return true;
    } catch (error) {
      registrarFallo('No se pudo guardar el dispositivo', error);
      return false;
    }
  }

  /// Best effort: si falla (sin red), la API lo borra cuando FCM lo invalide.
  Future<void> _quitarToken() async {
    final uid = _uid;
    _cambiarActivos(false);
    if (uid != null) {
      try {
        await registro.borrar(uid);
      } catch (error) {
        registrarFallo('No se pudo borrar el dispositivo', error);
      }
    }
    try {
      await mensajeria.borrarToken();
    } catch (error) {
      registrarFallo('No se pudo borrar el token de FCM', error);
    }
  }

  void _cambiarActivos(bool valor) {
    if (_activos == valor) return;
    _activos = valor;
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelarSuscripciones();
    _abrirAlertas.close();
    super.dispose();
  }
}
