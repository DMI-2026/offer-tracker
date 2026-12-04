import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias no sensibles de la pantalla de Ajustes.
abstract interface class PreferenciasAjustes {
  Future<bool> leerRecordatorioActivo();

  Future<void> guardarRecordatorioActivo(bool activo);
}

class PreferenciasAjustesLocales implements PreferenciasAjustes {
  PreferenciasAjustesLocales({SharedPreferencesAsync? preferencias})
      : _preferencias = preferencias ?? SharedPreferencesAsync();

  static const String _clave = 'recordatorio_precio_activo';
  final SharedPreferencesAsync _preferencias;

  @override
  Future<bool> leerRecordatorioActivo() async {
    return await _preferencias.getBool(_clave) ?? false;
  }

  @override
  Future<void> guardarRecordatorioActivo(bool activo) {
    return _preferencias.setBool(_clave, activo);
  }
}
