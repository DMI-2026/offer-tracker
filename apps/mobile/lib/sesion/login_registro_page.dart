import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/validacion.dart';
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

  int get _maxContrasena =>
      _registro ? LimitesApp.contrasenaMax : LimitesApp.contrasenaLoginMax;

  void _cambiarModo() {
    widget.controller.limpiarError();
    setState(() => _registro = !_registro);
  }

  Future<void> _recuperar() async {
    // El diálogo es dueño de su controlador y lo libera cuando termina su
    // animación de salida; antes se liberaba aquí mientras el TextField
    // seguía montado y la app lanzaba "used after being disposed".
    final correo = await showDialog<String>(
      context: context,
      builder: (context) => _DialogoRecuperar(correoInicial: _correo.text),
    );
    if (correo == null) return;
    final ok = await widget.controller.recuperarContrasena(correo);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Si el correo tiene una cuenta, te enviamos un enlace para '
                  'restablecer la contraseña.'
              : widget.controller.error.isEmpty
                  ? 'No se pudo enviar el correo.'
                  : widget.controller.error,
        ),
      ),
    );
  }

  Future<void> _enviar() async {
    if (_registro) {
      // El messenger es el de la app: el aviso sigue visible cuando la
      // puerta de sesión cambia a la pantalla principal.
      final messenger = ScaffoldMessenger.of(context);
      final ok = await widget.controller.registrar(
        nombre: _nombre.text,
        correo: _correo.text,
        contrasena: _contrasena.text,
      );
      final aviso = widget.controller.tomarAviso();
      if (ok && aviso.isNotEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(aviso)));
      }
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
                        const Icon(
                          Icons.local_offer_rounded,
                          size: 54,
                          color: ColoresApp.verdeOscuro,
                        ),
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
                            maxLength: LimitesApp.nombreMax,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(
                                LimitesApp.nombreMax,
                              ),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Nombre',
                              counterText: '',
                            ),
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          key: const Key('correo'),
                          controller: _correo,
                          keyboardType: TextInputType.emailAddress,
                          maxLength: LimitesApp.correoMax,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(
                              LimitesApp.correoMax,
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Correo',
                            prefixIcon: Icon(Icons.email_outlined),
                            counterText: '',
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('contrasena'),
                          controller: _contrasena,
                          obscureText: _ocultar,
                          maxLength: _maxContrasena,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(_maxContrasena),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline),
                            counterText: '',
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _ocultar = !_ocultar),
                              icon: Icon(
                                _ocultar
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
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
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(_registro ? 'Registrarme' : 'Entrar'),
                        ),
                        TextButton(
                          onPressed:
                              widget.controller.cargando ? null : _cambiarModo,
                          child: Text(
                            _registro ? 'Ya tengo cuenta' : 'Crear una cuenta',
                          ),
                        ),
                        if (!_registro)
                          TextButton(
                            key: const Key('recuperar-contrasena'),
                            onPressed:
                                widget.controller.cargando ? null : _recuperar,
                            child: const Text('¿Olvidaste tu contraseña?'),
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

class _DialogoRecuperar extends StatefulWidget {
  const _DialogoRecuperar({required this.correoInicial});

  final String correoInicial;

  @override
  State<_DialogoRecuperar> createState() => _DialogoRecuperarState();
}

class _DialogoRecuperarState extends State<_DialogoRecuperar> {
  late final _correo = TextEditingController(text: widget.correoInicial);

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Recuperar contraseña'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Te enviaremos un correo con el enlace para restablecerla.',
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('recuperar-correo'),
            controller: _correo,
            keyboardType: TextInputType.emailAddress,
            maxLength: LimitesApp.correoMax,
            inputFormatters: [
              LengthLimitingTextInputFormatter(LimitesApp.correoMax),
            ],
            decoration: const InputDecoration(
              labelText: 'Correo',
              counterText: '',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _correo.text),
          child: const Text('Enviar'),
        ),
      ],
    );
  }
}
