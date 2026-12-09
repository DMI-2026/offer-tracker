// Servicios de los reportes para el diseño de la web (CazaApp): repositorio de
// Firestore y capacidades del dispositivo (foto, ubicación, biometría). Son los
// mismos servicios ya probados de lib/capacidades/ y lib/reportes/; aquí solo
// se reúnen para poder sustituirlos por dobles en las pruebas.

import 'package:flutter/widgets.dart';

import '../capacidades/servicios_capacidades.dart';
import '../reportes/repositorio_reportes.dart';

class ServiciosReportes {
  ServiciosReportes({
    ServiciosCapacidades? capacidades,
    RepositorioReportes? repositorio,
  })  : _capacidades = capacidades,
        _repositorio = repositorio;

  ServiciosCapacidades? _capacidades;
  RepositorioReportes? _repositorio;

  /// Se crean al usarlos por primera vez: sin Firebase inicializado (pruebas
  /// que montan CazaApp sin reportes) nunca se tocan.
  ServiciosCapacidades get capacidades =>
      _capacidades ??= ServiciosCapacidades();

  RepositorioReportes get repositorio =>
      _repositorio ??= FirestoreReportesRepository();
}

class ServiciosReportesDe extends InheritedWidget {
  const ServiciosReportesDe({
    super.key,
    required this.servicios,
    required super.child,
  });

  final ServiciosReportes servicios;

  static final ServiciosReportes _porDefecto = ServiciosReportes();

  /// Sin un [ServiciosReportesDe] por encima se usan los servicios reales.
  static ServiciosReportes of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ServiciosReportesDe>()?.servicios ??
      _porDefecto;

  @override
  bool updateShouldNotify(ServiciosReportesDe oldWidget) =>
      servicios != oldWidget.servicios;
}
