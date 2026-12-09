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
import 'borrador_reporte.dart';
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
    this.borrador,
    this.abrirLector,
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

  /// «Reportar esta oferta»: producto, tienda y precio para prellenar.
  final BorradorReporte? borrador;

  /// Abre el lector y devuelve el código; por defecto [LectorQrPage]. Las
  /// pruebas lo sustituyen porque no hay cámara.
  final Future<String?> Function(BuildContext context)? abrirLector;

  @override
  State<ReportesPage> createState() => _ReportesPageState();

  static final RegExp _codigoPrevio = RegExp(r'(\s·\s)?Código: \S+');

  /// Agrega «Código: …» a la descripción (las reglas no tienen un campo para
  /// el código) sin tocar «Producto»; un código nuevo reemplaza al anterior.
  static String descripcionConCodigo(String descripcion, String codigo) {
    final linea = 'Código: $codigo';
    final previa = descripcion.replaceAll(_codigoPrevio, '').trim();
    if (previa.isEmpty) return linea;
    final espacio = LimitesApp.descripcionMax - linea.length - 3;
    return '${Validadores.recortar(previa, espacio)} · $linea';
  }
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
    _aplicarBorrador(widget.borrador);
  }

  @override
  void didUpdateWidget(ReportesPage anterior) {
    super.didUpdateWidget(anterior);
    if (!identical(widget.borrador, anterior.borrador)) {
      _aplicarBorrador(widget.borrador);
    }
  }

  void _aplicarBorrador(BorradorReporte? borrador) {
    if (borrador == null) return;
    _producto.text = borrador.producto;
    _tienda.text = borrador.tienda;
    _precio.text = borrador.precioTexto;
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
    final foto = await _capturarConCamara();
    if (foto != null && mounted) setState(() => _foto = foto);
  }

  /// Abre la cámara tras explicar el permiso; null si no se tomó la foto.
  /// Un rechazo (tipo o tamaño) se avisa sin romper la pantalla.
  Future<FotoCapturada?> _capturarConCamara() async {
    final ok = await pedirPermisoExplicado(
      context,
      titulo: 'Usar la cámara',
      explicacion:
          'Usamos la cámara sólo para tomar la foto del producto que estás reportando. La reducimos y se sube a tu cuenta: solo tú la ves. Si la niegas, puedes elegir una foto de la galería.',
      solicitar: widget.foto.solicitarCamara,
      abrirAjustes: widget.foto.abrirAjustes,
    );
    if (!ok) return null;
    return _revisarFoto(await widget.foto.tomarFoto());
  }

  Future<void> _elegirFoto() async {
    final foto = await _capturarDeGaleria();
    if (foto != null && mounted) setState(() => _foto = foto);
  }

  Future<FotoCapturada?> _capturarDeGaleria() async =>
      _revisarFoto(await widget.foto.elegirDeGaleria());

  FotoCapturada? _revisarFoto(FotoCapturada? foto) {
    if (foto == null && mounted) {
      if (widget.foto.ultimoError case final String error) _aviso(error);
    }
    return foto;
  }

  Future<void> _usarUbicacion() async {
    final ok = await pedirPermisoExplicado(
      context,
      // Si ya está concedido no se repite la explicación (#108).
      consultar: widget.ubicacion.estado,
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
        _zona.text = FormularioReporte.zonaCercana;
      });
    }
  }

  /// O2: explica la cámara antes de abrir el lector (si no está concedida)
  /// y anota el código en la descripción, sin sobrescribir «Producto».
  Future<void> _escanear() async {
    final ok = await pedirPermisoExplicado(
      context,
      titulo: 'Usar la cámara para escanear',
      explicacion:
          'Usamos la cámara sólo para leer el código de barras del producto y anotarlo en la descripción. No tomamos ni guardamos fotos. Si la niegas, puedes escribir los datos a mano.',
      consultar: widget.foto.estadoCamara,
      solicitar: widget.foto.solicitarCamara,
      abrirAjustes: widget.foto.abrirAjustes,
    );
    if (!ok || !mounted) return;
    final codigo = await (widget.abrirLector ?? _abrirLector)(context);
    if (codigo == null || !mounted) return;
    setState(() {
      _descripcion.text =
          ReportesPage.descripcionConCodigo(_descripcion.text, codigo);
    });
  }

  Future<String?> _abrirLector(BuildContext context) {
    // El lector puede detectar varias veces antes de cerrarse: solo el
    // primer código cierra la pantalla (sin doble `pop`).
    var entregado = false;
    return Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (lector) => LectorQrPage(
          servicio: widget.qr,
          abrirAjustes: widget.foto.abrirAjustes,
          alDetectar: (valor) {
            if (entregado) return;
            entregado = true;
            Navigator.of(lector).pop(valor);
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Verificación de correo (#39)
  // ---------------------------------------------------------------------

  /// Sin correo verificado las reglas rechazan crear o editar reportes; se
  /// explica aquí en lugar de mostrar un "sin permiso" genérico.
  bool _exigirCorreoVerificado() {
    if (_correoVerificado) return true;
    _aviso('Verifica tu correo para guardar o editar reportes.');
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
        'Confirma que quieres guardar este reporte de precio.',
      )) {
        return;
      }
    } else {
      // O1 sin biometría (o sin huellas registradas): diálogo de respaldo.
      final resumen = '${Validadores.limpiar(_producto.text)} · '
          '${Validadores.limpiar(_tienda.text)} · '
          '${FormatoPrecio.pesos(centavos)} MXN';
      final acepto = await confirmar(
        context,
        titulo: '¿Guardar este reporte?',
        mensaje: '$resumen\n\nRevisa que los datos sean correctos. Solo tú '
            'podrás ver este reporte.',
        cancelar: 'Revisar',
        aceptar: 'Guardar',
      );
      if (!acepto || !mounted) return;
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
      _zona.text = _zonas.first;
    });
    HapticFeedback.mediumImpact();
    // D-17: el reporte se guardó pero la foto no se pudo subir.
    if (widget.controller.avisoFoto case final String aviso) {
      _aviso(aviso);
      return;
    }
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
    final edicion = await DialogoEditarReporte.mostrar(
      context,
      reporte,
      tieneFoto: widget.controller.tieneFoto(reporte),
      fotoSoloLocal: widget.controller.fotoSoloLocal(reporte),
      alTomarFoto: _capturarConCamara,
      alElegirFoto: _capturarDeGaleria,
    );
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
      foto: edicion.foto,
      quitarFoto: edicion.quitarFoto,
      subirFotoLocal: edicion.subirFotoLocal,
    );
    if (!mounted) return;
    _aviso(
      ok
          ? 'Reporte actualizado.'
          : widget.controller.error ?? 'No se pudo actualizar.',
    );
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
                      const SizedBox(height: 4),
                      Text(
                        'Tus reportes son privados: solo tú puedes verlos.',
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
                        zona: _zona.text,
                        posicion: _posicion,
                        foto: _foto,
                        biometriaDisponible: _biometriaDisponible,
                        cargando: controller.cargando,
                        error: controller.error,
                        onEscanear: _escanear,
                        onUbicacion: _usarUbicacion,
                        onZona: (zona) => setState(() {
                          _zona.text = zona;
                          // Una zona elegida a mano reemplaza la ubicación,
                          // para no guardar datos que se contradicen.
                          if (zona != FormularioReporte.zonaCercana) {
                            _posicion = null;
                          }
                        }),
                        onCamara: _tomarFoto,
                        onGaleria: _elegirFoto,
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
