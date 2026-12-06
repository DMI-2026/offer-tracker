// El manifest de Android pide solo los permisos documentados en
// docs/permisos.md y no vuelve obligatorio el hardware que tiene alternativa.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  Iterable<String> permisos() => RegExp(
        r'<uses-permission\s+android:name="android\.permission\.(\w+)"',
      ).allMatches(manifest).map((m) => m.group(1)!);

  test('declara exactamente los permisos documentados', () {
    expect(permisos().toSet(), {
      'INTERNET',
      'POST_NOTIFICATIONS',
      'CAMERA',
      'ACCESS_COARSE_LOCATION',
      'USE_BIOMETRIC',
      'RECORD_AUDIO',
    });
  });

  test('no pide permisos de la lista prohibida', () {
    const prohibidos = [
      'ACCESS_FINE_LOCATION',
      'ACCESS_BACKGROUND_LOCATION',
      'READ_EXTERNAL_STORAGE',
      'WRITE_EXTERNAL_STORAGE',
      'READ_MEDIA_IMAGES',
      'READ_CONTACTS',
      'CALL_PHONE',
      'READ_SMS',
      'QUERY_ALL_PACKAGES',
    ];
    for (final permiso in prohibidos) {
      expect(manifest, isNot(contains('android.permission.$permiso')));
    }
  });

  test('ubicación y micrófono son hardware opcional', () {
    for (final hardware in ['location', 'microphone']) {
      expect(
        manifest,
        matches(RegExp(
          '<uses-feature\\s+android:name="android\\.hardware\\.$hardware"'
          '\\s+android:required="false"',
        )),
      );
    }
  });
}
