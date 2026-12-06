import 'package:connectivity_plus/connectivity_plus.dart';

import '../core/registro.dart';

/// F7: la app detecta la pérdida de red para poder avisar y ofrecer reintento.
abstract interface class ServicioConectividad {
  Future<bool> hayConexion();
}

class ServicioConectividadDispositivo implements ServicioConectividad {
  ServicioConectividadDispositivo({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> hayConexion() async {
    try {
      final resultados = await _connectivity.checkConnectivity();
      return resultados.any(
        (resultado) => resultado != ConnectivityResult.none,
      );
    } catch (error) {
      registrarFallo('No se pudo revisar la conexión', error);
      return false;
    }
  }
}
