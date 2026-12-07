import 'package:flutter/widgets.dart';

import '../reportes/borrador_reporte.dart';

/// Acciones de AppShell que necesitan widgets profundos (la tarjeta de una
/// oferta) sin pasar callbacks por cada página intermedia.
class AccionesNavegacion extends InheritedWidget {
  const AccionesNavegacion({
    super.key,
    required this.reportarOferta,
    required super.child,
  });

  /// Abre la pestaña Reportes con el formulario prellenado. `null` cuando la
  /// app no tiene Reportes (entonces la ficha no ofrece el botón).
  final ValueChanged<BorradorReporte>? reportarOferta;

  static AccionesNavegacion? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AccionesNavegacion>();

  @override
  bool updateShouldNotify(AccionesNavegacion anterior) =>
      anterior.reportarOferta != reportarOferta;
}
