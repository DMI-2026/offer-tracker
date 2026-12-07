import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../capacidades/flujo_permiso.dart';
import '../capacidades/servicio_biometria.dart';
import '../capacidades/servicio_compartir.dart';
import '../capacidades/servicio_contacto.dart';
import '../capacidades/servicio_foto.dart';
import '../capacidades/servicio_qr.dart';
import '../capacidades/servicio_ubicacion.dart';
import '../core/formato.dart';
import '../core/registro.dart';
import '../core/validacion.dart';
import '../diseno/dialogo_confirmacion.dart';
import '../capacidades/lector_qr_page.dart';
import '../sesion/usuario_sesion.dart';
import 'reporte.dart';
import 'reportes_controller.dart';
import 'widgets/aviso_verificar_correo.dart';
import 'widgets/confirmacion_animada.dart';
import 'widgets/dialogo_editar_reporte.dart';
import 'widgets/dialogo_foto_reporte.dart';
import 'widgets/dialogo_telefono.dart';
import 'widgets/formulario_reporte.dart';
import 'widgets/tarjeta_reporte.dart';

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
  bool _verificando = false;

  static const _zonas = ['Centro', 'Norte', 'Sur', 'Oriente', 'Poniente'];

  bool get _correoVerificado => widget.usuario.correoVerificado;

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

  String _resumen(Reporte reporte) =>
      '${reporte.producto} · ${reporte.tienda} · '
      '${FormatoPrecio.pesos(reporte.precioCentavos)} MXN';

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  // ---------------------------------------------------------------------
  // Capacidades del dispositivo (foto, ubicación, QR)
  // ---------------------------------------------------------------------

  Future<void> _tomarFoto() async {
    final ok = await pedirPermisoExplicado(
      context,
      titulo: 'Usar la cámara',
      explicacion:
          'Usamos la cámara sólo para tomar la foto del producto que estás reportando. La reducimos y se queda en tu teléfono: no se sube a ningún servidor. Si la niegas, puedes elegir una foto de la galería.',
      solicitar: widget.foto.solicitarCamara,
      abrirAjustes: widget.foto.abrirAjustes,
    );
    if (!ok) return;
    _mostrarFoto(await widget.foto.tomarFoto());
  }

  Future<void> _elegirFoto() async {
    _mostrarFoto(await widget.foto.elegirDeGaleria());
  }

  void _mostrarFoto(FotoCapturada? foto) {
    if (!mounted) return;
    if (foto != null) {
      setState(() => _foto = foto);
    } else if (widget.foto.ultimoError case final String error) {
      _aviso(error);
    }
  }

  Future<void> _usarUbicacion() async {
    final ok = await pedirPermisoExplicado(
      context,
      titulo: 'Usar tu ubicación',
      explicacion:
          'Usamos tu ubicación aproximada sólo al registrar un reporte, para saber en qué zona está la tienda. No la guardamos con precisión de metros. Si la niegas, puedes elegir una zona de la lista.',
      solicitar: widget.ubicacion.solicitar,
      abrirAjustes: widget.ubicacion.abrirAjustes,
    );
    if (!ok) return;
    if (!await widget.ubicacion.servicioActivo()) {
      if (!mounted) return;
      final abrir = await confirmar(
        context,
        titulo: 'Ubicación desactivada',
        mensaje:
            'El servicio de ubicación del dispositivo está apagado. Actívalo en Ajustes o elige una zona manualmente.',
        cancelar: 'Elegir zona',
        aceptar: 'Abrir ajustes',
      );
      if (abrir) await widget.ubicacion.abrirAjustesDelSistema();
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

  // ---------------------------------------------------------------------
  // Verificación de correo (#39)
  // ---------------------------------------------------------------------

  /// Sin correo verificado las reglas rechazan crear o editar reportes; se
  /// explica aquí en lugar de mostrar un "sin permiso" genérico.
  bool _exigirCorreoVerificado() {
    if (_correoVerificado) return true;
    _aviso('Verifica tu correo para publicar o editar reportes.');
    return false;
  }

  /// Envuelve una acción de verificación; `null` si no hay acción.
  VoidCallback? _accionVerificacion(Future<String> Function()? accion) {
    if (accion == null) return null;
    return () async {
      if (_verificando) return;
      setState(() => _verificando = true);
      var mensaje = 'No pudimos completar la operación. Intenta de nuevo.';
      try {
        mensaje = await accion();
      } catch (error) {
        // Errores inesperados (no AuthFailure): mensaje genérico en la UI y
        // en el log solo el tipo, sin correo ni detalles (#51).
        registrarFallo('Verificación de correo falló', error);
      } finally {
        if (mounted) setState(() => _verificando = false);
      }
      if (mounted) _aviso(mensaje);
    };
  }

  // ---------------------------------------------------------------------
  // Crear, editar, borrar y compartir
  // ---------------------------------------------------------------------

  Future<bool> _autorizar(String razon) async {
    if (!_biometriaDisponible) return true;
    final ok = await widget.biometria.autenticar(razon: razon);
    if (!ok && mounted) {
      _aviso('La confirmación biométrica no se completó.');
    }
    return ok;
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
      if (!await _autorizar(
        'Confirma que quieres publicar este reporte de precio.',
      )) {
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
    if (!creado) {
      _aviso(widget.controller.error ?? 'No se pudo guardar.');
      return;
    }
    _producto.clear();
    _tienda.clear();
    _precio.clear();
    _descripcion.clear();
    setState(() {
      _foto = null;
      _posicion = null;
      _confirmadoSinBiometria = false;
    });
    HapticFeedback.mediumImpact();
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) =>
          const ConfirmacionAnimada(mensaje: 'Reporte guardado en la nube.'),
    );
  }

  Future<void> _alElegir(Reporte reporte, AccionReporte accion) async {
    switch (accion) {
      case AccionReporte.verFoto:
        await mostrarFotoReporte(
          context,
          titulo: reporte.producto,
          lectura: widget.controller.leerFoto(reporte),
        );
      case AccionReporte.editar:
        await _editar(reporte);
      case AccionReporte.borrar:
        await _borrar(reporte);
      case AccionReporte.compartir:
        await widget.compartir.compartir(
          texto: _resumen(reporte),
          asunto: 'Cazaofertas',
        );
      case AccionReporte.whatsapp:
        await _enviarPorWhatsApp(reporte);
    }
  }

  Future<void> _editar(Reporte reporte) async {
    if (!_exigirCorreoVerificado()) return;
    final edicion = await DialogoEditarReporte.mostrar(context, reporte);
    if (edicion == null || !mounted) return;
    final centavos = Validadores.precioDesdeTexto(edicion.precio);
    final error = Validadores.tienda(edicion.tienda) ??
        (centavos == null ? Validadores.mensajePrecioTexto : null);
    if (error != null || centavos == null) {
      _aviso(error ?? 'Revisa la tienda y el precio.');
      return;
    }
    if (!await _autorizar('Confirma que quieres editar este reporte.')) return;
    final ok = await widget.controller.actualizar(
      reporte: reporte,
      producto: reporte.producto,
      tienda: edicion.tienda,
      precioCentavos: centavos,
      descripcion: reporte.descripcion,
      zona: reporte.zona,
    );
    if (mounted) _aviso(ok ? 'Reporte actualizado.' : 'No se pudo actualizar.');
  }

  Future<void> _borrar(Reporte reporte) async {
    final confirmo = await confirmar(
      context,
      titulo: '¿Borrar reporte?',
      mensaje: 'Se borrará "${reporte.producto}" de tu cuenta.',
      cancelar: 'Cancelar',
      aceptar: 'Borrar',
    );
    if (!confirmo) return;
    if (!await _autorizar('Confirma que quieres borrar este reporte.')) return;
    final ok = await widget.controller.borrar(reporte);
    if (ok) HapticFeedback.selectionClick();
    if (mounted) _aviso(ok ? 'Reporte borrado.' : 'No se pudo borrar.');
  }

  Future<void> _enviarPorWhatsApp(Reporte reporte) async {
    final telefono = await DialogoTelefono.mostrar(context);
    if (telefono == null) return;
    final enviado = await widget.contacto.enviarMensaje(
      telefono: telefono,
      mensaje: _resumen(reporte),
    );
    if (!enviado && mounted) {
      _aviso('Número no válido o WhatsApp no disponible.');
    }
  }

  // ---------------------------------------------------------------------
  // Vista
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar oferta')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          final reportes = controller.reportes;
          return SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        'Cuenta: ${widget.usuario.correo}',
                        style: tema.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      if (!_correoVerificado) ...[
                        AvisoVerificarCorreo(
                          correo: widget.usuario.correo,
                          verificando: _verificando,
                          onComprobar: _accionVerificacion(
                            widget.onComprobarVerificacion,
                          ),
                          onReenviar: _accionVerificacion(
                            widget.onReenviarVerificacion,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      FormularioReporte(
                        producto: _producto,
                        tienda: _tienda,
                        precio: _precio,
                        descripcion: _descripcion,
                        zonas: _zonas,
                        posicion: _posicion,
                        foto: _foto,
                        biometriaDisponible: _biometriaDisponible,
                        confirmado: _confirmadoSinBiometria,
                        cargando: controller.cargando,
                        error: controller.error,
                        onEscanear: _escanear,
                        onUbicacion: _usarUbicacion,
                        onZona: (zona) => setState(() => _zona.text = zona),
                        onCamara: _tomarFoto,
                        onGaleria: _elegirFoto,
                        onConfirmado: (valor) =>
                            setState(() => _confirmadoSinBiometria = valor),
                        onGuardar: controller.cargando || !_correoVerificado
                            ? null
                            : _guardar,
                      ),
                      const SizedBox(height: 16),
                      Text('Mis reportes', style: tema.textTheme.titleMedium),
                      if (controller.cargando && reportes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (reportes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text('Aún no tienes reportes guardados.'),
                          ),
                        ),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverList.builder(
                    itemCount: reportes.length,
                    itemBuilder: (context, indice) {
                      final reporte = reportes[indice];
                      return TarjetaReporte(
                        key: Key('reporte-${reporte.id}'),
                        reporte: reporte,
                        resumen: _resumen(reporte),
                        tieneFoto: controller.tieneFoto(reporte),
                        onAccion: (accion) => _alElegir(reporte, accion),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
