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
      // P3: reprogramar el recordatorio diario después de reiniciar.
      'RECEIVE_BOOT_COMPLETED',
    });
  });

  test('P3: declara los receptores de recordatorios programados', () {
    // Sin estos receptores flutter_local_notifications programa la alarma
    // pero el aviso nunca se muestra (ni se reprograma tras reiniciar).
    const paquete = 'com.dexterous.flutterlocalnotifications';
    expect(
      manifest,
      matches(RegExp(
        '<receiver\\s+android:exported="false"\\s+'
        'android:name="$paquete\\.ScheduledNotificationReceiver"',
      )),
    );
    final arranque = RegExp(
      '<receiver\\s+android:exported="false"\\s+'
      'android:name="$paquete\\.ScheduledNotificationBootReceiver">'
      '([\\s\\S]*?)</receiver>',
    ).firstMatch(manifest);
    expect(arranque, isNotNull);
    for (final accion in [
      'android.intent.action.BOOT_COMPLETED',
      'android.intent.action.MY_PACKAGE_REPLACED',
      'android.intent.action.QUICKBOOT_POWERON',
      'com.htc.intent.action.QUICKBOOT_POWERON',
    ]) {
      expect(arranque!.group(1), contains('android:name="$accion"'));
    }
  });

  test('voz: puede ver el servicio de reconocimiento (Android 11+)', () {
    final consultas = RegExp(r'<queries>([\s\S]*?)</queries>')
        .firstMatch(manifest)!
        .group(1)!;
    expect(
      consultas,
      contains('<action android:name="android.speech.RecognitionService"/>'),
    );
    // El del motor de Flutter se conserva.
    expect(
      consultas,
      contains('<action android:name="android.intent.action.PROCESS_TEXT"/>'),
    );
  });

  test('«Ir» a la tienda: puede ver apps que abren https (Android 11+)', () {
    final consultas = RegExp(r'<queries>([\s\S]*?)</queries>')
        .firstMatch(manifest)!
        .group(1)!;
    // Sin esto canLaunchUrl devuelve false y el botón «Ir» no hacía nada.
    for (final esquema in ['https', 'http']) {
      expect(
        RegExp(
          r'<intent>\s*<action android:name="android.intent.action.VIEW"/>\s*'
          '<data android:scheme="$esquema"/>\\s*</intent>',
        ).hasMatch(consultas),
        isTrue,
        reason: 'falta la consulta VIEW $esquema',
      );
    }
  });

  test('O1: MainActivity es FlutterFragmentActivity (lo exige local_auth)', () {
    final actividad = File(
      'android/app/src/main/kotlin/mx/edu/utez/cazaofertas/MainActivity.kt',
    ).readAsStringSync();
    expect(
        actividad, contains('class MainActivity : FlutterFragmentActivity()'));
    expect(
      actividad,
      isNot(contains('io.flutter.embedding.android.FlutterActivity\n')),
    );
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
