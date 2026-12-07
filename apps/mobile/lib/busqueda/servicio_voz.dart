import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

import '../core/registro.dart';

/// Voz → texto para buscar sin escribir. Detrás de una interfaz para poder
/// probar la pantalla sin permisos de micrófono.
abstract interface class ServicioVoz {
  Future<bool> disponible();
  Future<String?> escuchar();
}

class ServicioVozDispositivo implements ServicioVoz {
  ServicioVozDispositivo({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  /// Español de México: los nombres de productos y tiendas son los de aquí.
  static const idioma = 'es-MX';

  final SpeechToText _speech;

  @override
  Future<bool> disponible() async {
    try {
      return await _speech.initialize(onError: (_) {}, onStatus: (_) {});
    } catch (error) {
      registrarFallo('Reconocimiento de voz no disponible', error);
      return false;
    }
  }

  @override
  Future<String?> escuchar() async {
    if (!await disponible()) return null;
    final completador = Completer<String?>();
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: idioma,
        listenMode: ListenMode.confirmation,
      ),
      onResult: (resultado) {
        if (!resultado.finalResult || completador.isCompleted) return;
        final texto = resultado.recognizedWords.trim();
        completador.complete(texto.isEmpty ? null : texto);
      },
    );
    final texto = await completador.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => null,
    );
    await _speech.stop();
    return texto;
  }
}

class ServicioVozFalso implements ServicioVoz {
  ServicioVozFalso({this.resultado = 'audífonos', this.hayServicio = true});

  final String? resultado;
  final bool hayServicio;
  int llamadas = 0;

  @override
  Future<bool> disponible() async => hayServicio;

  @override
  Future<String?> escuchar() async {
    llamadas++;
    return resultado;
  }
}
