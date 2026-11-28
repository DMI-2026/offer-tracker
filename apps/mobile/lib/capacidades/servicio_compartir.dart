import 'package:share_plus/share_plus.dart';

/// O10: compartir una comparación con la hoja de compartir del sistema.
abstract interface class ServicioCompartir {
  Future<void> compartir({required String texto, String? asunto});
}

class ServicioCompartirSistema implements ServicioCompartir {
  @override
  Future<void> compartir({required String texto, String? asunto}) async {
    await SharePlus.instance.share(
      ShareParams(text: texto, subject: asunto),
    );
  }
}
