import 'servicio_biometria.dart';
import 'servicio_compartir.dart';
import 'servicio_contacto.dart';
import 'servicio_foto.dart';
import 'servicio_qr.dart';
import 'servicio_ubicacion.dart';

/// Composición de las capacidades del dispositivo. Cada servicio se puede
/// reemplazar por un doble en las pruebas desde este único punto.
class ServiciosCapacidades {
  ServiciosCapacidades({
    ServicioFoto? foto,
    ServicioAlmacenamientoFotos? fotosLocales,
    ServicioUbicacion? ubicacion,
    ServicioBiometria? biometria,
    ServicioQr? qr,
    ServicioCompartir? compartir,
    ServicioContacto? contacto,
  })  : foto = foto ?? ServicioFotoDispositivo(),
        fotosLocales = fotosLocales ?? AlmacenamientoFotosLocal(),
        ubicacion = ubicacion ?? ServicioUbicacionDispositivo(),
        biometria = biometria ?? ServicioBiometriaDispositivo(),
        qr = qr ?? ServicioQrDispositivo(),
        compartir = compartir ?? ServicioCompartirSistema(),
        contacto = contacto ?? ServicioContactoSistema();

  final ServicioFoto foto;
  final ServicioAlmacenamientoFotos fotosLocales;
  final ServicioUbicacion ubicacion;
  final ServicioBiometria biometria;
  final ServicioQr qr;
  final ServicioCompartir compartir;
  final ServicioContacto contacto;
}
