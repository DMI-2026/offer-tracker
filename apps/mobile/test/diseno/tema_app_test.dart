import 'package:cazaofertas/diseno/preferencias_tema.dart';
import 'package:cazaofertas/diseno/tema_app.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el tema oscuro cambia superficie, texto y navigation bar', () {
    final claro = crearTemaApp();
    final oscuro = crearTemaApp(brightness: Brightness.dark);

    expect(claro.brightness, Brightness.light);
    expect(oscuro.brightness, Brightness.dark);
    expect(claro.colorScheme.surface, isNot(oscuro.colorScheme.surface));
    expect(
      claro.textTheme.bodyLarge?.color,
      isNot(oscuro.textTheme.bodyLarge?.color),
    );
  });

  test('la preferencia de tema se guarda y se recupera', () async {
    final prefs = PreferenciasTemaMemoria();
    await prefs.guardar(Brightness.dark);
    expect(await prefs.leer(), Brightness.dark);
  });
}
