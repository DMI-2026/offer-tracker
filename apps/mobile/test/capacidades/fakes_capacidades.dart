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

/// Doble del almacenamiento de fotos (D-17): recuerda qué fotos hay con
/// claves `uid/reporteId` (nube o copia local, da igual para el controlador).
class AlmacenFotosFalso implements ServicioAlmacenamientoFotos {
  final Set<String> existentes = {};
  final List<String> guardadas = [];
  final List<String> borradas = [];
  final List<String> leidas = [];
  Uint8List bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
  final List<String> subidasLocales = [];
  bool fallarLectura = false;
  bool fallarGuardado = false;
  bool fallarBorrado = false;

  @override
  Future<void> guardar({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    if (fallarGuardado) throw Exception('sin red');
    guardadas.add('$uid/$reporteId');
    existentes.add('$uid/$reporteId');
  }

  @override
  Future<bool> subirCopiaLocal({
    required String uid,
    required String reporteId,
  }) async {
    if (!existentes.contains('$uid/$reporteId')) return false;
    subidasLocales.add('$uid/$reporteId');
    return true;
  }

  @override
  Future<void> borrar({required String uid, required String reporteId}) async {
    if (fallarBorrado) throw Exception('sin red');
    borradas.add('$uid/$reporteId');
    existentes.remove('$uid/$reporteId');
  }

  @override
  Future<bool> existe({required String uid, required String reporteId}) async =>
      existentes.contains('$uid/$reporteId');

  @override
  Future<Uint8List?> leer({
    required String uid,
    required String reporteId,
  }) async {
    leidas.add('$uid/$reporteId');
    if (fallarLectura) throw Exception('disco');
    return existentes.contains('$uid/$reporteId') ? bytes : null;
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
