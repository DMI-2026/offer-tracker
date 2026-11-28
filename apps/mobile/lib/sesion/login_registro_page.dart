import 'package:flutter/material.dart';

import '../diseno/tema_app.dart';
import 'auth_controller.dart';

class LoginRegistroPage extends StatefulWidget {
  const LoginRegistroPage({super.key, required this.controller});

  final AuthController controller;

  @override
  State<LoginRegistroPage> createState() => _LoginRegistroPageState();
}

class _LoginRegistroPageState extends State<LoginRegistroPage> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _registro = false;
  bool _ocultar = true;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  void _cambiarModo() {
    widget.controller.limpiarError();
    setState(() => _registro = !_registro);
  }

  Future<void> _enviar() async {
    if (_registro) {
      await widget.controller.registrar(
        nombre: _nombre.text,
        correo: _correo.text,
        contrasena: _contrasena.text,
      );
    } else {
      await widget.controller.iniciarSesion(
        correo: _correo.text,
        contrasena: _contrasena.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ListenableBuilder(
                    listenable: widget.controller,
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.local_offer_rounded,
                            size: 54, color: ColoresApp.verdeOscuro),
                        const SizedBox(height: 14),
                        Text(
                          _registro ? 'Crea tu cuenta' : 'Inicia sesión',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _registro
                              ? 'Guarda tus alertas y ofertas en la nube.'
                              : 'Vuelve a tus productos y alertas guardadas.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        if (_registro) ...[
                          TextField(
                            key: const Key('nombre'),
                            controller: _nombre,
                            decoration:
                                const InputDecoration(labelText: 'Nombre'),
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          key: const Key('correo'),
                          controller: _correo,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Correo',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('contrasena'),
                          controller: _contrasena,
                          obscureText: _ocultar,
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _ocultar = !_ocultar),
                              icon: Icon(_ocultar
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                            ),
                          ),
                          onSubmitted: (_) => _enviar(),
                        ),
                        if (widget.controller.error.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            widget.controller.error,
                            key: const Key('error-auth'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed:
                              widget.controller.cargando ? null : _enviar,
                          child: widget.controller.cargando
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(_registro ? 'Registrarme' : 'Entrar'),
                        ),
                        TextButton(
                          onPressed:
                              widget.controller.cargando ? null : _cambiarModo,
                          child: Text(_registro
                              ? 'Ya tengo cuenta'
                              : 'Crear una cuenta'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
