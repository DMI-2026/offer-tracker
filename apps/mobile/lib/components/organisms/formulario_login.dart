import 'package:flutter/material.dart';

class FormularioLogin extends StatefulWidget {
  final TextEditingController correoController;
  final TextEditingController contrasenaController;
  final String error;
  final bool cargando;
  final VoidCallback onLogin;
  final VoidCallback onIrARegistro;

  const FormularioLogin({
    super.key,
    required this.correoController,
    required this.contrasenaController,
    required this.error,
    required this.cargando,
    required this.onLogin,
    required this.onIrARegistro,
  });

  @override
  State<FormularioLogin> createState() => _FormularioLoginState();
}

class _FormularioLoginState extends State<FormularioLogin> {
  bool _ocultarContrasena = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Inicia sesión',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: widget.correoController,
          decoration: const InputDecoration(
            labelText: 'Correo',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: widget.contrasenaController,
          decoration: InputDecoration(
            labelText: 'Contraseña',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(
                _ocultarContrasena ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: () =>
                  setState(() => _ocultarContrasena = !_ocultarContrasena),
            ),
          ),
          obscureText: _ocultarContrasena,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => widget.cargando ? null : widget.onLogin(),
        ),
        if (widget.error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.error,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: widget.cargando ? null : widget.onLogin,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: widget.cargando
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Entrar'),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: widget.onIrARegistro,
          child: const Text('Crear una cuenta'),
        ),
      ],
    );
  }
}
