import 'package:flutter/material.dart';

import '../models/usuario.dart';
import '../viewmodels/auth_view_model.dart';
import 'login_view.dart';
import 'registro_view.dart';

/// Decide qué vista mostrar a partir del estado de autenticación.
/// No apila rutas innecesarias: cambia reactivamente entre Login, Registro
/// y la pantalla principal.
class PuertaSesionView extends StatefulWidget {
  final AuthViewModel viewModel;
  final Widget? child;
  final Widget Function(
    BuildContext context,
    Usuario usuario,
    VoidCallback onCerrarSesion,
  )? homeBuilder;

  const PuertaSesionView({
    super.key,
    required this.viewModel,
    this.child,
    this.homeBuilder,
  }) : assert(child != null || homeBuilder != null,
            'Debes proporcionar child o homeBuilder');

  @override
  State<PuertaSesionView> createState() => _PuertaSesionViewState();
}

class _PuertaSesionViewState extends State<PuertaSesionView> {
  bool _mostrarRegistro = false;

  void _cambiarA({required bool registro}) {
    widget.viewModel.limpiarError();
    setState(() => _mostrarRegistro = registro);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final usuario = widget.viewModel.usuario;
        if (usuario != null) {
          if (widget.homeBuilder != null) {
            return widget.homeBuilder!(
              context,
              usuario,
              widget.viewModel.cerrarSesion,
            );
          }
          return widget.child!;
        }

        if (_mostrarRegistro) {
          return RegistroView(
            viewModel: widget.viewModel,
            onIrALogin: () => _cambiarA(registro: false),
          );
        }

        return LoginView(
          viewModel: widget.viewModel,
          onIrARegistro: () => _cambiarA(registro: true),
        );
      },
    );
  }
}
