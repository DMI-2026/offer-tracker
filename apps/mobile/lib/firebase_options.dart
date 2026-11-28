import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Configuración pública del proyecto Firebase de Cazaofertas.
///
/// Este proyecto registra solamente la aplicación Android. Si se agrega otra
/// plataforma, su configuración debe incorporarse mediante FlutterFire CLI.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Firebase no está configurado para web en este proyecto.',
      );
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }

    throw UnsupportedError(
      'Firebase solo está configurado para Android en este proyecto.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD5OiyBVm8SHSooSjlI7Il58CXGd6aF4Z4',
    appId: '1:682089056559:android:94377285a736c0f244f9da',
    messagingSenderId: '682089056559',
    projectId: 'offer-tracker-10c',
    storageBucket: 'offer-tracker-10c.firebasestorage.app',
  );
}
