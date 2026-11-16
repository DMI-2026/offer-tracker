import 'package:flutter/material.dart';

class FormularioRegistro extends StatefulWidget {
  final TextEditingController nombreController;
  final TextEditingController correoController;
  final TextEditingController contrasenaController;
  final String error;
  final bool cargando;
  final VoidCallback onRegistrar;
  final VoidCallback onIrALogin;

  const FormularioRegistro({
    super.key,
    required this.nombreController,
    required this.correoController,
    required this.contrasenaController,
    required this.error,
    required this.cargando,
    required this.onRegistrar,
    required this.onIrALogin,
  });

  @override
  State<FormularioRegistro> createState() => _FormularioRegistroState();
}

class _FormularioRegistroState extends State<FormularioRegistro> {
  bool _ocultarContrasena = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Crea tu cuenta',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: widget.nombreController,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            border: OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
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
          onSubmitted: (_) => widget.cargando ? null : widget.onRegistrar(),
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
          onPressed: widget.cargando ? null : widget.onRegistrar,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: widget.cargando
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Registrarme'),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: widget.onIrALogin,
          child: const Text('Ya tengo cuenta'),
        ),
      ],
    );
  }
}
