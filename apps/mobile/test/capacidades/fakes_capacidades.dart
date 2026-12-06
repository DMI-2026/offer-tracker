import 'dart:typed_data';

import 'package:cazaofertas/capacidades/estado_permiso.dart';
import 'package:cazaofertas/capacidades/servicio_biometria.dart';
import 'package:cazaofertas/capacidades/servicio_compartir.dart';
import 'package:cazaofertas/capacidades/servicio_contacto.dart';
import 'package:cazaofertas/capacidades/servicio_foto.dart';
import 'package:cazaofertas/capacidades/servicio_qr.dart';
import 'package:cazaofertas/capacidades/servicio_ubicacion.dart';

class FotoFalsa implements ServicioFoto {
  FotoFalsa({this.estado = EstadoPermiso.concedido, this.devolverFoto = true});

  EstadoPermiso estado;
  bool devolverFoto;
  int solicitudes = 0;
  int ajustesAbiertos = 0;
  @override
  String? ultimoError;

  static const foto = FotoCapturada(ruta: 'foto.jpg', nombre: 'foto.jpg');

  @override
  Future<FotoCapturada?> tomarFoto() async =>
      devolverFoto && estado == EstadoPermiso.concedido ? foto : null;

  @override
  Future<FotoCapturada?> elegirDeGaleria() async => devolverFoto ? foto : null;

  @override
  Future<EstadoPermiso> estadoCamara() async => estado;

  @override
  Future<EstadoPermiso> solicitarCamara() async {
    solicitudes++;
    return estado;
  }

  @override
  Future<void> abrirAjustes() async {
    ajustesAbiertos++;
  }
}

class AlmacenFotosFalso implements ServicioAlmacenamientoFotos {
  final List<String> subidas = [];
  final List<String> borradas = [];
  final List<String> descargadas = [];
  Uint8List bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
  bool fallarDescarga = false;

  @override
  Future<void> subir({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    subidas.add('$uid/$reporteId');
  }

  @override
  Future<void> borrar({required String uid, required String reporteId}) async {
    borradas.add('$uid/$reporteId');
  }

  @override
  Future<Uint8List> descargar({
    required String uid,
    required String reporteId,
  }) async {
    descargadas.add('$uid/$reporteId');
    if (fallarDescarga) throw Exception('sin red');
    return bytes;
  }
}

class UbicacionFalsa implements ServicioUbicacion {
  UbicacionFalsa({
    this.estadoPermiso = EstadoPermiso.concedido,
    this.gpsActivo = true,
  });

  EstadoPermiso estadoPermiso;
  bool gpsActivo;
  int solicitudes = 0;

  @override
  Future<bool> servicioActivo() async => gpsActivo;

  @override
  Future<EstadoPermiso> estado() async => estadoPermiso;

  @override
  Future<EstadoPermiso> solicitar() async {
    solicitudes++;
    return estadoPermiso;
  }

  @override
  Future<PosicionAproximada?> obtener() async =>
      const PosicionAproximada(latitud: 19.7, longitud: -101.2);

  @override
  Future<void> abrirAjustes() async {}

  @override
  Future<void> abrirAjustesDelSistema() async {}
}

class BiometriaFalsa implements ServicioBiometria {
  BiometriaFalsa({this.hayBiometria = true, this.resultado = true});

  bool hayBiometria;
  bool resultado;
  int llamadas = 0;

  @override
  Future<bool> disponible() async => hayBiometria;

  @override
  Future<bool> autenticar({required String razon}) async {
    llamadas++;
    return resultado;
  }
}

class QrFalso implements ServicioQr {
  @override
  String? normalizar(String? valor) => valor?.trim().toUpperCase();

  @override
  bool esCodigoValido(String valor) => valor.isNotEmpty;
}

class CompartirFalso implements ServicioCompartir {
  String? ultimoTexto;

  @override
  Future<void> compartir({required String texto, String? asunto}) async {
    ultimoTexto = texto;
  }
}

class ContactoFalso implements ServicioContacto {
  final List<Uri> urls = [];

  @override
  bool esTelefonoValido(String valor) =>
      valor.replaceAll(RegExp(r'\D'), '').length >= 10;

  @override
  Future<bool> enviarMensaje({
    required String telefono,
    required String mensaje,
  }) async {
    if (!esTelefonoValido(telefono)) return false;
    urls.add(
      Uri.https('wa.me', '/${telefono.replaceAll(RegExp(r'\D'), '')}', {
        'text': mensaje,
      }),
    );
    return true;
  }
}
