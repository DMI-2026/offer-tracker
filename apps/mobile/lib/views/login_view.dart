import 'package:flutter/material.dart';

import '../components/organisms/formulario_login.dart';
import '../viewmodels/auth_view_model.dart';

class LoginView extends StatefulWidget {
  final AuthViewModel viewModel;
  final VoidCallback onIrARegistro;

  const LoginView({
    super.key,
    required this.viewModel,
    required this.onIrARegistro,
  });

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  void _enviar() {
    widget.viewModel.iniciarSesion(
      correo: _correo.text,
      contrasena: _contrasena.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ListenableBuilder(
              listenable: widget.viewModel,
              builder: (context, _) => FormularioLogin(
                correoController: _correo,
                contrasenaController: _contrasena,
                error: widget.viewModel.error,
                cargando: widget.viewModel.cargando,
                onLogin: _enviar,
                onIrARegistro: widget.onIrARegistro,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
