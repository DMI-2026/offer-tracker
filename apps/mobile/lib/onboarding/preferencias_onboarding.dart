import 'package:shared_preferences/shared_preferences.dart';

abstract interface class PreferenciasOnboarding {
  Future<bool> yaVisto();
  Future<void> marcarVisto();
}

class PreferenciasOnboardingLocales implements PreferenciasOnboarding {
  static const _clave = 'cazaofertas.onboarding.v1';

  @override
  Future<bool> yaVisto() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_clave) ?? false;
  }

  @override
  Future<void> marcarVisto() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_clave, true);
  }
}

class PreferenciasOnboardingMemoria implements PreferenciasOnboarding {
  PreferenciasOnboardingMemoria({this.visto = false});

  bool visto;

  @override
  Future<bool> yaVisto() async => visto;

  @override
  Future<void> marcarVisto() async => visto = true;
}
