import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../capacidades/estado_permiso.dart';
import '../capacidades/servicio_biometria.dart';
import '../capacidades/servicio_compartir.dart';
import '../capacidades/servicio_contacto.dart';
import '../capacidades/servicio_foto.dart';
import '../capacidades/servicio_qr.dart';
import '../capacidades/servicio_ubicacion.dart';
import '../core/formato.dart';
import '../core/registro.dart';
import '../core/validacion.dart';
import '../diseno/tema_app.dart';
import '../lector_qr_page.dart';
import '../sesion/usuario_sesion.dart';
import 'reporte.dart';
import 'reportes_controller.dart';

class ReportesPage extends StatefulWidget {
  const ReportesPage({
    super.key,
    required this.controller,
    required this.usuario,
    required this.foto,
    required this.ubicacion,
    required this.biometria,
    required this.compartir,
    required this.contacto,
    required this.qr,
    this.onReenviarVerificacion,
    this.onComprobarVerificacion,
  });

  final ReportesController controller;
  final UsuarioSesion usuario;
  final ServicioFoto foto;
  final ServicioUbicacion ubicacion;
  final ServicioBiometria biometria;
  final ServicioCompartir compartir;
  final ServicioContacto contacto;
  final ServicioQr qr;

  /// #39: acciones para verificar el correo (vienen del AuthController).
  final Future<String> Function()? onReenviarVerificacion;
  final Future<String> Function()? onComprobarVerificacion;

  @override
  State<ReportesPage> createState() => _ReportesPageState();
}

class _ReportesPageState extends State<ReportesPage> {
  final _producto = TextEditingController();
  final _tienda = TextEditingController();
  final _precio = TextEditingController();
  final _descripcion = TextEditingController();
  final _zona = TextEditingController(text: 'Centro');

  FotoCapturada? _foto;
  PosicionAproximada? _posicion;
  bool _biometriaDisponible = false;
  bool _confirmadoSinBiometria = false;

  static const _zonas = ['Centro', 'Norte', 'Sur', 'Oriente', 'Poniente'];

  @override
  void initState() {
    super.initState();
    widget.biometria.disponible().then((disponible) {
      if (!mounted) return;
      setState(() => _biometriaDisponible = disponible);
    });
    widget.controller.cargar();
  }

  @override
  void dispose() {
    _producto.dispose();
    _tienda.dispose();
    _precio.dispose();
    _descripcion.dispose();
    _zona.dispose();
    super.dispose();
  }

  String _precioTexto(int centavos) => '${FormatoPrecio.pesos(centavos)} MXN';

  Future<bool> _pedirPermiso({
    required String titulo,
    required String explicacion,
    required Future<EstadoPermiso> Function() solicitar,
    required Future<void> Function() abrirAjustes,
  }) async {
    final acepto = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(explicacion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (acepto != true) return false;
    final estado = await solicitar();
    if (estado == EstadoPermiso.concedido) return true;
    if (estado == EstadoPermiso.denegadoPermanentemente) {
      if (!mounted) return false;
      final abrir = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Permiso bloqueado'),
          content: Text(
            '$titulo está bloqueado. Ve a Ajustes del sistema y habilítalo para usar esta función; mientras tanto puedes continuar sin ella.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continuar sin'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Abrir ajustes'),
            ),
          ],
        ),
      );
      if (abrir == true) await abrirAjustes();
    }
    return false;
  }

  Future<void> _tomarFoto() async {
    final ok = await _pedirPermiso(
      titulo: 'Usar la cámara',
      explicacion:
          'Usamos la cámara sólo para tomar la foto del producto que estás reportando. La reducimos antes de subirla y sólo la ves tú. Si la niegas, puedes elegir una foto de la galería.',
      solicitar: widget.foto.solicitarCamara,
      abrirAjustes: widget.foto.abrirAjustes,
    );
    if (!ok) return;
    final foto = await widget.foto.tomarFoto();
    if (!mounted) return;
    if (foto != null) {
      setState(() => _foto = foto);
    } else if (widget.foto.ultimoError != null) {
      _aviso(widget.foto.ultimoError!);
    }
  }

  Future<void> _elegirFoto() async {
    final foto = await widget.foto.elegirDeGaleria();
    if (!mounted) return;
    if (foto != null) {
      setState(() => _foto = foto);
    } else if (widget.foto.ultimoError != null) {
      _aviso(widget.foto.ultimoError!);
    }
  }

  Future<void> _usarUbicacion() async {
    final ok = await _pedirPermiso(
      titulo: 'Usar tu ubicación',
      explicacion:
          'Usamos tu ubicación aproximada sólo al registrar un reporte, para saber en qué zona está la tienda. No la guardamos con precisión de metros. Si la niegas, puedes elegir una zona de la lista.',
      solicitar: widget.ubicacion.solicitar,
      abrirAjustes: widget.ubicacion.abrirAjustes,
    );
    if (!ok) return;
    if (!await widget.ubicacion.servicioActivo()) {
      if (!mounted) return;
      final abrir = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ubicación desactivada'),
          content: const Text(
            'El servicio de ubicación del dispositivo está apagado. Actívalo en Ajustes o elige una zona manualmente.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Elegir zona'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Abrir ajustes'),
            ),
          ],
        ),
      );
      if (abrir == true) await widget.ubicacion.abrirAjustesDelSistema();
      return;
    }
    final posicion = await widget.ubicacion.obtener();
    if (posicion != null && mounted) {
      setState(() {
        _posicion = posicion;
        _zona.text = 'Cercana a mi ubicación';
      });
    }
  }

  Future<void> _escanear() async {
    final codigo = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => LectorQrPage(
          servicio: widget.qr,
          alDetectar: (valor) => Navigator.of(context).pop(valor),
        ),
      ),
    );
    if (codigo != null && mounted) setState(() => _producto.text = codigo);
  }

  bool get _correoVerificado => widget.usuario.correoVerificado;
  bool _verificando = false;

  /// #39: sin correo verificado las reglas rechazan crear o editar reportes;
  /// se explica aquí en lugar de mostrar un "sin permiso" genérico.
  bool _exigirCorreoVerificado() {
    if (_correoVerificado) return true;
    _aviso('Verifica tu correo para publicar o editar reportes.');
    return false;
  }

  Future<void> _accionVerificacion(Future<String> Function()? accion) async {
    if (accion == null || _verificando) return;
    setState(() => _verificando = true);
    var mensaje = 'No pudimos completar la operación. Intenta de nuevo.';
    try {
      mensaje = await accion();
    } catch (error) {
      // Errores inesperados (no AuthFailure): mensaje genérico en la UI y en
      // el log solo el tipo, sin correo ni detalles (#51).
      registrarFallo('Verificación de correo falló', error);
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
    if (!mounted) return;
    _aviso(mensaje);
  }

  Widget _avisoVerificarCorreo(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      key: const Key('aviso-verificar-correo'),
      color: esquema.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Verifica tu correo para publicar',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Te enviamos un enlace a ${widget.usuario.correo}. Mientras no '
              'lo abras no puedes crear ni editar reportes ni subir fotos: así '
              'evitamos cuentas falsas. Puedes seguir consultando y borrando '
              'lo que ya publicaste.',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonal(
                  key: const Key('verificacion-comprobar'),
                  onPressed:
                      widget.onComprobarVerificacion == null || _verificando
                          ? null
                          : () => _accionVerificacion(
                                widget.onComprobarVerificacion,
                              ),
                  child: const Text('Ya lo verifiqué'),
                ),
                TextButton(
                  key: const Key('verificacion-reenviar'),
                  onPressed:
                      widget.onReenviarVerificacion == null || _verificando
                          ? null
                          : () => _accionVerificacion(
                                widget.onReenviarVerificacion,
                              ),
                  child: const Text('Reenviar correo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _guardar() async {
    if (!_exigirCorreoVerificado()) return;
    final error = ReportesController.validar(
      producto: _producto.text,
      tienda: _tienda.text,
      precio: _precio.text,
    );
    if (error.isNotEmpty) {
      _aviso(error);
      return;
    }
    final centavos = Validadores.precioDesdeTexto(_precio.text);
    if (centavos == null) {
      _aviso('Escribe un precio válido.');
      return;
    }
    if (_biometriaDisponible) {
      final ok = await widget.biometria.autenticar(
        razon: 'Confirma que quieres publicar este reporte de precio.',
      );
      if (!ok) {
        _aviso('La confirmación biométrica no se completó.');
        return;
      }
    } else if (!_confirmadoSinBiometria) {
      _aviso('Confirma que los datos del reporte son correctos.');
      return;
    }
    final creado = await widget.controller.crear(
      producto: _producto.text,
      tienda: _tienda.text,
      precioCentavos: centavos,
      descripcion: _descripcion.text,
      zona: _zona.text,
      foto: _foto,
      posicion: _posicion,
    );
    if (!mounted) return;
    if (creado) {
      _producto.clear();
      _tienda.clear();
      _precio.clear();
      _descripcion.clear();
      setState(() {
        _foto = null;
        _posicion = null;
        _confirmadoSinBiometria = false;
      });
      await _mostrarExito('Reporte guardado en la nube.');
    } else {
      _aviso(widget.controller.error ?? 'No se pudo guardar.');
    }
  }

  Future<bool> _autorizar(String razon) async {
    if (!_biometriaDisponible) return true;
    final ok = await widget.biometria.autenticar(razon: razon);
    if (!ok && mounted) {
      _aviso('La confirmación biométrica no se completó.');
    }
    return ok;
  }

  Future<void> _mostrarExito(String mensaje) async {
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _ConfirmacionAnimada(mensaje: mensaje),
    );
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _borrar(Reporte reporte) async {
    final confirmo = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar reporte?'),
        content: Text('Se borrará "${reporte.producto}" de tu cuenta.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmo != true) return;
    if (!await _autorizar('Confirma que quieres borrar este reporte.')) return;
    final ok = await widget.controller.borrar(reporte);
    if (ok) HapticFeedback.selectionClick();
    if (mounted) _aviso(ok ? 'Reporte borrado.' : 'No se pudo borrar.');
  }

  Future<void> _editar(Reporte reporte) async {
    if (!_exigirCorreoVerificado()) return;
    final precio = TextEditingController(text: '${reporte.precioCentavos}');
    final tienda = TextEditingController(text: reporte.tienda);
    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar reporte'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: tienda,
              maxLength: LimitesApp.tiendaMax,
              inputFormatters: [
                LengthLimitingTextInputFormatter(LimitesApp.tiendaMax),
              ],
              decoration: const InputDecoration(
                labelText: 'Tienda',
                counterText: '',
              ),
            ),
            TextField(
              controller: precio,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: const InputDecoration(
                labelText: 'Precio en centavos',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final tiendaTexto = tienda.text;
    final centavos = Validadores.precioDesdeTexto(precio.text);
    tienda.dispose();
    precio.dispose();
    if (resultado != true) return;
    final error = Validadores.tienda(tiendaTexto) ??
        (centavos == null
            ? 'El precio debe ser un entero positivo en centavos.'
            : null);
    if (error != null || centavos == null) {
      _aviso(error ?? 'Revisa la tienda y el precio.');
      return;
    }
    if (!await _autorizar('Confirma que quieres editar este reporte.')) return;
    final ok = await widget.controller.actualizar(
      reporte: reporte,
      producto: reporte.producto,
      tienda: tiendaTexto,
      precioCentavos: centavos,
      descripcion: reporte.descripcion,
      zona: reporte.zona,
    );
    if (mounted) _aviso(ok ? 'Reporte actualizado.' : 'No se pudo actualizar.');
  }

  String _resumen(Reporte reporte) =>
      '${reporte.producto} · ${reporte.tienda} · ${_precioTexto(reporte.precioCentavos)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar oferta')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Cuenta: ${widget.usuario.correo}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                if (!_correoVerificado) ...[
                  _avisoVerificarCorreo(context),
                  const SizedBox(height: 8),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nuevo reporte',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: const Key('reporte-producto'),
                          controller: _producto,
                          maxLength: LimitesApp.productoMax,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(
                              LimitesApp.productoMax,
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Producto',
                            counterText: '',
                            suffixIcon: IconButton(
                              key: const Key('reporte-escanear'),
                              tooltip: 'Escanear código (O2)',
                              icon: const Icon(Icons.qr_code_scanner),
                              onPressed: _escanear,
                            ),
                          ),
                        ),
                        TextField(
                          key: const Key('reporte-tienda'),
                          controller: _tienda,
                          maxLength: LimitesApp.tiendaMax,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(
                              LimitesApp.tiendaMax,
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Tienda',
                            counterText: '',
                          ),
                        ),
                        TextField(
                          key: const Key('reporte-precio'),
                          controller: _precio,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(11),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Precio en centavos',
                          ),
                        ),
                        TextField(
                          controller: _descripcion,
                          maxLength: LimitesApp.descripcionMax,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(
                              LimitesApp.descripcionMax,
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Descripción (opcional)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            FilledButton.tonal(
                              key: const Key('reporte-ubicacion'),
                              onPressed: _usarUbicacion,
                              child: const Text('Usar mi ubicación'),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: const Key('reporte-zona'),
                                initialValue: _zonas.first,
                                items: _zonas
                                    .map(
                                      (z) => DropdownMenuItem(
                                        value: z,
                                        child: Text(z),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (valor) =>
                                    setState(() => _zona.text = valor ?? ''),
                                decoration: const InputDecoration(
                                  labelText: 'Zona manual',
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_posicion != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Ubicación aproximada: ${_posicion!.latitud.toStringAsFixed(3)}, ${_posicion!.longitud.toStringAsFixed(3)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            FilledButton.tonal(
                              key: const Key('reporte-camara'),
                              onPressed: _tomarFoto,
                              child: const Text('Tomar foto'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              key: const Key('reporte-galeria'),
                              onPressed: _elegirFoto,
                              child: const Text('Elegir de galería'),
                            ),
                          ],
                        ),
                        if (_foto != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_foto!.ruta),
                                height: 120,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        if (_biometriaDisponible)
                          const Text('Confirmación biométrica al guardar (O1).')
                        else
                          CheckboxListTile(
                            key: const Key('reporte-confirmo'),
                            value: _confirmadoSinBiometria,
                            onChanged: (valor) => setState(
                              () => _confirmadoSinBiometria = valor ?? false,
                            ),
                            title: const Text(
                              'Confirmo que los datos del reporte son correctos',
                            ),
                          ),
                        const SizedBox(height: 8),
                        FilledButton(
                          key: const Key('reporte-guardar'),
                          onPressed:
                              widget.controller.cargando || !_correoVerificado
                                  ? null
                                  : _guardar,
                          child: widget.controller.cargando
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(),
                                )
                              : const Text('Guardar reporte'),
                        ),
                        if (widget.controller.error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              widget.controller.error!,
                              key: const Key('reporte-error'),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Mis reportes',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (widget.controller.cargando &&
                    widget.controller.reportes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (widget.controller.reportes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('Aún no tienes reportes guardados.'),
                    ),
                  )
                else
                  ...widget.controller.reportes.map(
                    (reporte) => Card(
                      key: Key('reporte-${reporte.id}'),
                      child: ListTile(
                        title: Text(_resumen(reporte)),
                        subtitle: Text(
                          '${reporte.zona}${reporte.fotoUrl.isEmpty ? '' : ' · con foto'}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (accion) async {
                            switch (accion) {
                              case 'editar':
                                await _editar(reporte);
                              case 'borrar':
                                await _borrar(reporte);
                              case 'compartir':
                                await widget.compartir.compartir(
                                  texto: _resumen(reporte),
                                  asunto: 'Cazaofertas',
                                );
                              case 'whatsapp':
                                final telefono = await _pedirTelefono();
                                if (telefono != null) {
                                  final enviado =
                                      await widget.contacto.enviarMensaje(
                                    telefono: telefono,
                                    mensaje: _resumen(reporte),
                                  );
                                  if (!enviado && mounted) {
                                    _aviso(
                                      'Número no válido o WhatsApp no disponible.',
                                    );
                                  }
                                }
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'editar',
                              child: Text('Editar'),
                            ),
                            PopupMenuItem(
                              value: 'borrar',
                              child: Text('Borrar'),
                            ),
                            PopupMenuItem(
                              value: 'compartir',
                              child: Text('Compartir'),
                            ),
                            PopupMenuItem(
                              value: 'whatsapp',
                              child: Text('Enviar por WhatsApp'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<String?> _pedirTelefono() async {
    final control = TextEditingController();
    final resultado = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar por WhatsApp'),
        content: TextField(
          controller: control,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(15),
          ],
          decoration: const InputDecoration(
            labelText: 'Teléfono a 10 dígitos',
            hintText: '55 1234 5678',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, control.text),
            child: const Text('Abrir WhatsApp'),
          ),
        ],
      ),
    );
    control.dispose();
    return resultado;
  }
}

class _ConfirmacionAnimada extends StatefulWidget {
  const _ConfirmacionAnimada({required this.mensaje});

  final String mensaje;

  @override
  State<_ConfirmacionAnimada> createState() => _ConfirmacionAnimadaState();
}

class _ConfirmacionAnimadaState extends State<_ConfirmacionAnimada>
    with SingleTickerProviderStateMixin {
  late final AnimationController _control;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    Future<void>.delayed(const Duration(milliseconds: 1300), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: CurvedAnimation(
                parent: _control,
                curve: Curves.elasticOut,
              ),
              child: Container(
                width: 78,
                height: 78,
                decoration: const BoxDecoration(
                  color: ColoresApp.lima,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 44,
                  color: ColoresApp.verdeOscuro,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.mensaje,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}
