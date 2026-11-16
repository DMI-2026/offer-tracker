import 'package:flutter/material.dart';

import '../viewmodels/auth_view_model.dart';
import 'login_view.dart';
import 'registro_view.dart';

/// Decide qué vista mostrar a partir del estado de autenticación.
/// No apila rutas innecesarias: cambia reactivamente entre Login, Registro
/// y la pantalla principal.
class PuertaSesionView extends StatefulWidget {
  final AuthViewModel viewModel;
  final Widget child;

  const PuertaSesionView({
    super.key,
    required this.viewModel,
    required this.child,
  });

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
        if (widget.viewModel.usuario != null) {
          return widget.child;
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
