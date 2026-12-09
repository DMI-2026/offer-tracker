// Acceso: panel de autenticación con el diseño amarillo de Cazaofertas,
// conectado al AuthRepository nativo (Firebase Auth + flutter_secure_storage).

import 'package:flutter/material.dart';

import '../core/validacion.dart';
import 'identidad.dart';
import 'sesion.dart';
import 'ui.dart';

/// Recuperar contraseña es un apartado propio, no una variante del login.
Future<void> mostrarRecuperar(BuildContext context, String correoInicial) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Caza.papel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _Recuperar(correoInicial: correoInicial),
  );
}

class _Recuperar extends StatefulWidget {
  const _Recuperar({required this.correoInicial});

  final String correoInicial;

  @override
  State<_Recuperar> createState() => _RecuperarState();
}

class _RecuperarState extends State<_Recuperar> {
  late final _correo = TextEditingController(text: widget.correoInicial);
  bool _cargando = false;
  String _error = '';
  String _ok = '';

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final correo = _correo.text.trim();
    setState(() {
      _error = '';
      _ok = '';
    });
    final problema = Validadores.correo(correo);
    if (problema != null) {
      setState(() => _error = problema);
      return;
    }
    setState(() => _cargando = true);
    try {
      await TiendasDe.of(context).recuperarContrasena(correo);
      setState(
        () => _ok =
            'Listo. Si hay una cuenta con ese correo, te enviamos el enlace. Revisa también la carpeta de spam.',
      );
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Cazaofertas',
                    style: TextStyle(
                      fontFamily: Caza.display,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Caza.tinta,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  iconSize: 18,
                  icon: const Icon(Icons.close_rounded),
                  color: Caza.tinta,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Recuperar contraseña',
              style: TextStyle(
                fontFamily: Caza.display,
                fontSize: 24,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: Caza.tinta,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Escribe el correo de tu cuenta y te enviamos un enlace para crear una contraseña nueva. El enlace caduca en una hora.',
              style: TextStyle(
                fontFamily: Caza.ui,
                fontSize: 12.5,
                height: 1.5,
                color: Caza.muted,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Caza.tarjeta,
                borderRadius: BorderRadius.circular(Caza.rSm),
                border: Border.all(color: Caza.linea, width: 1.5),
              ),
              alignment: Alignment.center,
              child: TextField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 14,
                  color: Caza.tinta,
                ),
                decoration: const InputDecoration(
                  hintText: 'tu@correo.com',
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                _error,
                style: const TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 12,
                  color: Caza.rosaTexto,
                ),
              ),
            ],
            if (_ok.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                _ok,
                style: const TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 12,
                  height: 1.5,
                  color: Color(0xFF0B7A55),
                ),
              ),
            ],
            const SizedBox(height: 16),
            CazaBoton(
              texto: 'Enviar enlace',
              bloque: true,
              cargando: _cargando,
              alTocar: _enviar,
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Volver a iniciar sesión',
                  style: TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Caza.tinta,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Abre el panel de inicio de sesión / registro. Devuelve `true` si la persona
/// autenticó su cuenta.
Future<bool> mostrarAcceso(BuildContext context, {String? aviso}) async {
  final resultado = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Caza.papel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _Acceso(aviso: aviso),
  );
  return resultado ?? false;
}

class _Acceso extends StatefulWidget {
  const _Acceso({this.aviso});

  final String? aviso;

  @override
  State<_Acceso> createState() => _AccesoState();
}

class _AccesoState extends State<_Acceso> {
  bool _registro = false;
  bool _verPass = false;
  bool _cargando = false;
  String _error = '';

  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nombre, _correo, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _entrar() async {
    final estado = TiendasDe.of(context);
    final errorCorreo = Validadores.correo(_correo.text);
    if (errorCorreo != null ||
        _pass.text.isEmpty ||
        _pass.text.length > LimitesApp.contrasenaLoginMax) {
      setState(() => _error = errorCorreo ?? 'Escribe tu contraseña.');
      return;
    }
    setState(() {
      _error = '';
      _cargando = true;
    });
    try {
      await estado.iniciarSesion(_correo.text, _pass.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = Auth.mensajeDeFalla(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _registrar() async {
    final estado = TiendasDe.of(context);
    final problema = Auth.validarRegistro(
      _nombre.text,
      _correo.text,
      _pass.text,
      _pass2.text,
    );
    if (problema != null) {
      setState(() => _error = problema.mensaje);
      return;
    }
    setState(() {
      _error = '';
      _cargando = true;
    });
    try {
      final usuario = await estado.registrar(
        _nombre.text,
        _correo.text,
        _pass.text,
      );
      if (!mounted) return;
      final mensajero = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      if (usuario != null) {
        mensajero.showSnackBar(
          SnackBar(
            content: Text(
              usuario.verificacionEnviada
                  ? 'Cuenta creada. Revisa tu correo para verificarla.'
                  : 'Cuenta creada. Puedes reenviar el correo de verificación desde Cuenta.',
            ),
            backgroundColor: Caza.tinta,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = Auth.mensajeDeFalla(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.sizeOf(context).height;
    final fuerza = Auth.fuerza(_pass.text);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: alto * 0.92),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontFamily: Caza.display,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: Caza.tinta,
                        ),
                        children: [
                          TextSpan(text: 'Caza'),
                          TextSpan(
                            text: 'ofertas',
                            style: TextStyle(color: Caza.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    iconSize: 18,
                    icon: const Icon(Icons.close_rounded),
                    color: Caza.tinta,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (widget.aviso != null && widget.aviso!.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Caza.arena,
                    borderRadius: BorderRadius.circular(Caza.rSm),
                    border: Border.all(color: Caza.linea),
                  ),
                  child: Text(
                    widget.aviso!,
                    style: const TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Caza.tinta,
                    ),
                  ),
                ),
              ],
              const Text(
                'Buenas decisiones\nempiezan aquí.',
                style: TextStyle(
                  fontFamily: Caza.display,
                  fontSize: 28,
                  height: 1.12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.9,
                  color: Caza.tinta,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tu cuenta, tus guardados y tus alertas se sincronizan de forma segura con Firebase.',
                style: TextStyle(
                  fontFamily: Caza.ui,
                  fontSize: 12.5,
                  height: 1.5,
                  color: Caza.muted,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Caza.arena,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _TabAuth(
                      texto: 'Iniciar sesión',
                      activa: !_registro,
                      alTocar: () => setState(() {
                        _registro = false;
                        _error = '';
                      }),
                    ),
                    _TabAuth(
                      texto: 'Crear cuenta',
                      activa: _registro,
                      alTocar: () => setState(() {
                        _registro = true;
                        _error = '';
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (_registro) ...[
                _Campo(
                  etiqueta: 'Nombre',
                  controlador: _nombre,
                  pista: 'Tu nombre',
                ),
                const SizedBox(height: 12),
              ],
              _Campo(
                etiqueta: 'Correo',
                controlador: _correo,
                pista: 'tu@correo.com',
                tipo: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _Campo(
                etiqueta: 'Contraseña',
                controlador: _pass,
                pista: _registro ? 'Mínimo 10 caracteres' : 'Tu contraseña',
                oculto: !_verPass,
                alCambiar: (_) => setState(() {}),
              ),
              if (_registro) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: EdgeInsets.only(right: i == 3 ? 0 : 4),
                          decoration: BoxDecoration(
                            color: fuerza > i ? Caza.tinta : Caza.linea,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _Campo(
                  etiqueta: 'Repite la contraseña',
                  controlador: _pass2,
                  pista: 'Otra vez',
                  oculto: !_verPass,
                ),
              ],
              const SizedBox(height: 10),
              InkWell(
                onTap: () => setState(() => _verPass = !_verPass),
                child: Row(
                  children: [
                    Icon(
                      _verPass
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 18,
                      color: Caza.tinta,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Mostrar contraseña',
                      style: TextStyle(
                        fontFamily: Caza.ui,
                        fontSize: 12,
                        color: Caza.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  _error,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 12,
                    color: Caza.rosaTexto,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              CazaBoton(
                texto: _registro ? 'Crear cuenta' : 'Entrar',
                bloque: true,
                cargando: _cargando,
                alTocar: _registro ? _registrar : _entrar,
              ),
              const SizedBox(height: 6),
              if (!_registro) ...[
                TextButton(
                  onPressed: () {
                    // Se cierra el login antes de abrir recuperación: son dos
                    // apartados distintos y no deben quedar uno encima del otro.
                    final navegador = Navigator.of(context);
                    final correo = _correo.text;
                    navegador.pop();
                    mostrarRecuperar(navegador.context, correo);
                  },
                  child: const Text(
                    '¿Olvidaste tu contraseña?',
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12,
                      color: Caza.muted,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _registro = true),
                  child: const Text(
                    '¿No tienes cuenta? Crea una',
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Caza.tinta,
                    ),
                  ),
                ),
              ] else
                TextButton(
                  onPressed: () => setState(() => _registro = false),
                  child: const Text(
                    'Ya tengo cuenta',
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Caza.tinta,
                    ),
                  ),
                ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text(
                    'Seguir sin sesión',
                    style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12,
                      color: Caza.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabAuth extends StatelessWidget {
  const _TabAuth({
    required this.texto,
    required this.activa,
    required this.alTocar,
  });

  final String texto;
  final bool activa;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: alTocar,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Caza.raya,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: activa ? Caza.tarjeta : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: activa ? Caza.sombra : null,
          ),
          child: Text(
            texto,
            style: TextStyle(
              fontFamily: Caza.ui,
              fontSize: 12.5,
              fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
              color: activa ? Caza.tinta : Caza.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({
    required this.etiqueta,
    required this.controlador,
    required this.pista,
    this.oculto = false,
    this.tipo,
    this.alCambiar,
  });

  final String etiqueta;
  final TextEditingController controlador;
  final String pista;
  final bool oculto;
  final TextInputType? tipo;
  final ValueChanged<String>? alCambiar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(
            fontFamily: Caza.ui,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: Caza.muted,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Caza.tarjeta,
            borderRadius: BorderRadius.circular(Caza.rSm),
            border: Border.all(color: Caza.linea, width: 1.5),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: controlador,
            obscureText: oculto,
            keyboardType: tipo,
            onChanged: alCambiar,
            style: const TextStyle(
              fontFamily: Caza.ui,
              fontSize: 14,
              color: Caza.tinta,
            ),
            decoration: InputDecoration(
              hintText: pista,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }
}
