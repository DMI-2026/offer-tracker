import 'package:cazaofertas/core/app_check.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Doble de FirebaseAppCheck: registra los proveedores o falla al activar.
class _AppCheckFalso implements FirebaseAppCheck {
  _AppCheckFalso({this.fallar = false});

  final bool fallar;
  AndroidAppCheckProvider? android;
  AppleAppCheckProvider? apple;

  @override
  Future<void> activate({
    WebProvider? webProvider,
    WebProvider? providerWeb,
    AndroidProvider androidProvider = AndroidProvider.playIntegrity,
    AppleProvider appleProvider = AppleProvider.deviceCheck,
    AndroidAppCheckProvider providerAndroid =
        const AndroidPlayIntegrityProvider(),
    AppleAppCheckProvider providerApple = const AppleDeviceCheckProvider(),
    WindowsAppCheckProvider providerWindows = const WindowsDebugProvider(),
  }) async {
    if (fallar) throw Exception('sin Play Services');
    android = providerAndroid;
    apple = providerApple;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('en release usa Play Integrity y DeviceCheck (#39)', () async {
    final appCheck = _AppCheckFalso();
    await activarAppCheck(appCheck: appCheck, depuracion: false);
    expect(appCheck.android, isA<AndroidPlayIntegrityProvider>());
    expect(appCheck.apple, isA<AppleDeviceCheckProvider>());
  });

  test('en depuración usa el proveedor de depuración', () async {
    final appCheck = _AppCheckFalso();
    await activarAppCheck(appCheck: appCheck, depuracion: true);
    expect(appCheck.android, isA<AndroidDebugProvider>());
    expect(appCheck.apple, isA<AppleDebugProvider>());
  });

  test('si App Check no se puede activar, la app arranca igual', () async {
    await expectLater(
      activarAppCheck(
          appCheck: _AppCheckFalso(fallar: true), depuracion: false),
      completes,
    );
  });
}
