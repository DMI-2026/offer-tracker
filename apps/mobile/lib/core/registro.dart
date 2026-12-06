import 'package:flutter/foundation.dart';

/// Registra un fallo con su contexto y solo el tipo de error.
///
/// El mensaje del error puede traer correos, rutas o tokens, así que nunca se
/// imprime: basta el tipo para diagnosticar sin exponer datos personales.
void registrarFallo(String contexto, Object error) =>
    debugPrint('$contexto: ${error.runtimeType}');
