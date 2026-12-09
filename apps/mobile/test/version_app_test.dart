import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:cazaofertas/version_app.dart';

void main() {
  test('la versión de Ajustes coincide con pubspec.yaml', () {
    final linea = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    expect(linea.trim(), 'version: $versionApp+$compilacionApp');
  });

  test('el texto visible lleva versión y compilación', () {
    expect(versionVisible, 'Versión $versionApp ($compilacionApp)');
  });
}
