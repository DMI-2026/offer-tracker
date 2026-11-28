// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class PreferenciasTema {
  Future<Brightness> leer();
  Future<void> guardar(Brightness brightness);
}

class PreferenciasTemaLocales implements PreferenciasTema {
  static const _clave = 'cazaofertas.tema';

  @override
  Future<Brightness> leer() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_clave) == 'oscuro'
        ? Brightness.dark
        : Brightness.light;
  }

  @override
  Future<void> guardar(Brightness brightness) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _clave,
      brightness == Brightness.dark ? 'oscuro' : 'claro',
    );
  }
}

class PreferenciasTemaMemoria implements PreferenciasTema {
  PreferenciasTemaMemoria({this.inicial = Brightness.light});

  Brightness inicial;
  late Brightness _actual = inicial;

  @override
  Future<Brightness> leer() async => _actual;

  @override
  Future<void> guardar(Brightness brightness) async => _actual = brightness;
}
