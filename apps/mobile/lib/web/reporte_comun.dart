// Piezas compartidas por «Reportar precio» y «Mis reportes»: campo de texto
// con el estilo Caza, captura de foto con su permiso y confirmación biométrica.

import 'package:flutter/material.dart';

import '../capacidades/flujo_permiso.dart';
import '../capacidades/servicio_biometria.dart';
import '../capacidades/servicio_foto.dart';
import 'identidad.dart';

/// docs/permisos.md §2: texto previo al permiso de la cámara.
const textoPermisoCamara =
    'Usamos la cámara sólo para tomar la foto del producto que estás reportando. La reducimos y se sube a tu cuenta: solo tú la ves. Si la niegas, puedes elegir una foto de la galería.';

const mensajeSinCamara =
    'Sin permiso de cámara: puedes elegir una foto de la galería.';

const mensajeBiometriaNoCompletada =
    'La confirmación biométrica no se completó.';

/// Abre la cámara (tras explicar el permiso) o la galería y devuelve la foto ya
/// reducida y validada (JPEG real, a lo más 300 000 bytes), o null. Un rechazo
/// o un permiso negado se avisan con [avisar]; la galería siempre queda como
/// alternativa y no pide permisos (selector del sistema).
Future<FotoCapturada?> capturarFotoReporte(
  BuildContext context,
  ServicioFoto servicio, {
  required bool camara,
  required void Function(String mensaje) avisar,
}) async {
  if (camara) {
    final concedido = await pedirPermisoExplicado(
      context,
      titulo: 'Usar la cámara',
      explicacion: textoPermisoCamara,
      consultar: servicio.estadoCamara,
      solicitar: servicio.solicitarCamara,
      abrirAjustes: servicio.abrirAjustes,
    );
    if (!concedido) {
      avisar(mensajeSinCamara);
      return null;
    }
  }
  final foto =
      camara ? await servicio.tomarFoto() : await servicio.elegirDeGaleria();
  if (foto == null) {
    final error = servicio.ultimoError;
    if (error != null) avisar(error);
  }
  return foto;
}

/// O1: confirma una acción con biometría. Sin biometría disponible (o sin
/// huellas registradas) se usa [respaldo], un diálogo de confirmación; sin
/// respaldo se da por confirmada. Devuelve false si se rechazó.
Future<bool> autorizarConBiometria(
  ServicioBiometria biometria, {
  required String razon,
  required void Function(String mensaje) avisar,
  Future<bool> Function()? respaldo,
}) async {
  if (await biometria.disponible()) {
    final ok = await biometria.autenticar(razon: razon);
    if (!ok) avisar(mensajeBiometriaNoCompletada);
    return ok;
  }
  return respaldo == null ? true : await respaldo();
}

const estiloEtiquetaReporte = TextStyle(
  fontFamily: Caza.ui,
  fontSize: 10,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.3,
  color: Caza.muted,
);

/// Campo de texto con el borde de los demás formularios de la app.
class CampoReporte extends StatelessWidget {
  const CampoReporte({
    super.key,
    required this.controlador,
    required this.pista,
    this.numerico = false,
    this.lineas = 1,
  });

  final TextEditingController controlador;
  final String pista;
  final bool numerico;
  final int lineas;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: lineas > 1 ? 64 : 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Caza.papel,
        borderRadius: BorderRadius.circular(Caza.rSm),
        border: Border.all(color: Caza.linea, width: 1.5),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: controlador,
        maxLines: lineas,
        keyboardType: numerico
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        style: const TextStyle(
          fontFamily: Caza.ui,
          fontSize: 13.5,
          color: Caza.tinta,
        ),
        decoration: InputDecoration(
          hintText: pista,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
