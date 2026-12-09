// Reportar precio: mismo apartado que la web (foto + zona + precio).
// Usa los servicios ya probados de la app: ReportesController (crea
// reportes/{uid}_N y sube la foto a fotos/{id}, D-17), ServicioFoto (P1),
// ServicioUbicacion (P2) y ServicioBiometria (O1).

import 'dart:io';

import 'package:flutter/material.dart';

import '../capacidades/flujo_permiso.dart';
import '../capacidades/servicio_foto.dart';
import '../capacidades/servicio_ubicacion.dart';
import '../core/formato.dart';
import '../diseno/dialogo_confirmacion.dart';
import '../reportes/reportes_controller.dart';
import 'datos.dart';
import 'identidad.dart';
import 'reporte_comun.dart';
import 'servicios_reportes.dart';
import 'ui.dart';

const _zonas = [
  'Centro',
  'Norte',
  'Sur',
  'Oriente',
  'Poniente',
  'Plaza comercial',
  'Periferia',
  'En línea',
];

/// Zona que se usa cuando la ubicación aproximada reemplaza a la lista (P2).
const zonaCercana = 'Cercana a mi ubicación';

/// docs/permisos.md §2: texto previo al permiso de ubicación.
const textoPermisoUbicacion =
    'Usamos tu ubicación aproximada sólo al registrar un reporte, para saber en qué zona está la tienda. No la guardamos con precisión de metros. Si la niegas, puedes elegir una zona de la lista.';

Future<void> mostrarReportar(BuildContext context, Producto producto) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Caza.papel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _Reportar(producto: producto),
  );
}

class _Reportar extends StatefulWidget {
  const _Reportar({required this.producto});

  final Producto producto;

  @override
  State<_Reportar> createState() => _ReportarState();
}

class _ReportarState extends State<_Reportar> {
  late final TextEditingController _precio;
  late final TextEditingController _tienda;
  final _descripcion = TextEditingController();

  late final ServiciosReportes _servicios = ServiciosReportesDe.of(context);
  ReportesController? _controller;

  FotoCapturada? _foto;
  PosicionAproximada? _posicion;
  String _zona = _zonas.first;
  bool _cargando = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final mejor = widget.producto.mejor;
    _precio = TextEditingController(text: '${(mejor.precio / 100).round()}');
    _tienda = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tienda.text.isEmpty) {
      final mejor = widget.producto.mejor;
      _tienda.text = TiendasDe.of(context).tiendas[mejor.t]?.nombre ?? '';
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _precio.dispose();
    _tienda.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  void _avisarError(String mensaje) {
    if (mounted) setState(() => _error = mensaje);
  }

  // P1: cámara con su permiso explicado, o galería como alternativa.
  Future<void> _capturar({required bool camara}) async {
    setState(() => _error = '');
    final foto = await capturarFotoReporte(
      context,
      _servicios.capacidades.foto,
      camara: camara,
      avisar: _avisarError,
    );
    if (foto != null && mounted) setState(() => _foto = foto);
  }

  // P2: la ubicación se pide al tocar «Usar mi ubicación», tras explicarla. Si
  // se niega, está bloqueada o el GPS está apagado, queda la zona de la lista.
  Future<void> _usarUbicacion() async {
    setState(() => _error = '');
    final ubicacion = _servicios.capacidades.ubicacion;
    final concedido = await pedirPermisoExplicado(
      context,
      consultar: ubicacion.estado,
      titulo: 'Usar tu ubicación',
      explicacion: textoPermisoUbicacion,
      solicitar: ubicacion.solicitar,
      abrirAjustes: ubicacion.abrirAjustes,
    );
    if (!concedido) {
      _avisarError('Sin ubicación: elige una zona de la lista.');
      return;
    }
    if (!await ubicacion.servicioActivo()) {
      if (!mounted) return;
      final abrir = await confirmar(
        context,
        titulo: 'Ubicación desactivada',
        mensaje:
            'El servicio de ubicación del dispositivo está apagado. Actívalo en Ajustes o elige una zona manualmente.',
        cancelar: 'Elegir zona',
        aceptar: 'Abrir ajustes',
      );
      if (abrir) await ubicacion.abrirAjustesDelSistema();
      return;
    }
    PosicionAproximada? posicion;
    try {
      posicion = await ubicacion.obtener();
    } catch (_) {
      posicion = null;
    }
    if (!mounted) return;
    if (posicion == null) {
      _avisarError('No pudimos ubicarte: elige una zona de la lista.');
      return;
    }
    setState(() {
      _posicion = posicion;
      _zona = zonaCercana;
    });
  }

  // O1: biometría antes de publicar; sin biometría, diálogo de respaldo.
  Future<bool> _autorizarPublicar(int pesos) {
    final resumen =
        '${widget.producto.nombre} · ${_tienda.text.trim()} · ${FormatoPrecio.pesos(pesos * 100)} MXN';
    return autorizarConBiometria(
      _servicios.capacidades.biometria,
      razon: 'Confirma que quieres guardar este reporte de precio.',
      avisar: _avisarError,
      respaldo: () => confirmar(
        context,
        titulo: '¿Guardar este reporte?',
        mensaje: '$resumen\n\nRevisa que los datos sean correctos. Solo tú '
            'podrás ver este reporte.',
        cancelar: 'Revisar',
        aceptar: 'Guardar',
      ),
    );
  }

  Future<void> _guardar() async {
    final estado = TiendasDe.of(context);
    final sesion = estado.sesion;
    final pesos = int.tryParse(_precio.text.trim());
    setState(() => _error = '');
    if (pesos == null || pesos < 1) {
      setState(() => _error = 'Escribe el precio que viste.');
      return;
    }
    if (_tienda.text.trim().length < 2) {
      setState(() => _error = 'Escribe el nombre de la tienda.');
      return;
    }
    if (sesion == null) {
      setState(() => _error = 'Inicia sesión para guardar el reporte.');
      return;
    }
    if (!sesion.correoVerificado) {
      setState(() => _error = 'Verifica tu correo para poder reportar.');
      return;
    }
    if (!await _autorizarPublicar(pesos) || !mounted) return;
    final controller = _controller ??= ReportesController(
      repositorio: _servicios.repositorio,
      fotos: _servicios.capacidades.almacenFotos,
      uid: sesion.id,
    );
    setState(() => _cargando = true);
    final nombre = widget.producto.nombre;
    final creado = await controller.crear(
      producto: nombre.length > 120 ? nombre.substring(0, 120) : nombre,
      tienda: _tienda.text,
      precioCentavos: pesos * 100,
      descripcion: _descripcion.text,
      zona: _zona,
      foto: _foto,
      posicion: _zona == zonaCercana ? _posicion : null,
    );
    if (!mounted) return;
    if (!creado) {
      setState(() {
        _cargando = false;
        _error = controller.error ?? 'No se pudo guardar. Revisa tu conexión.';
      });
      return;
    }
    // D-17: si la foto no se pudo subir, el reporte se conserva y se avisa.
    final mensaje = controller.avisoFoto ?? 'Reporte guardado.';
    final mensajero = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    mensajero.showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Caza.tinta),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Reportar precio', style: _titulo),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    iconSize: 18,
                    icon: const Icon(Icons.close_rounded),
                    color: Caza.tinta,
                  ),
                ],
              ),
              Text(widget.producto.nombre, style: _nombre),
              const SizedBox(height: 14),
              const Text('PRECIO QUE VISTE', style: estiloEtiquetaReporte),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: CampoReporte(
                      controlador: _precio,
                      pista: 'Precio en pesos',
                      numerico: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CampoReporte(controlador: _tienda, pista: 'Tienda'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'FOTO DEL PRODUCTO (OPCIONAL)',
                style: estiloEtiquetaReporte,
              ),
              const SizedBox(height: 6),
              Container(
                height: 110,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Caza.arena,
                  borderRadius: BorderRadius.circular(Caza.rSm),
                  border: Border.all(color: Caza.linea, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: _foto == null
                    ? const Icon(
                        Icons.photo_camera_outlined,
                        color: Caza.muted,
                        size: 26,
                      )
                    : Image.file(
                        File(_foto!.ruta),
                        key: const Key('vista-previa-foto'),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => const Icon(
                          Icons.image_outlined,
                          color: Caza.muted,
                          size: 26,
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: CazaBoton(
                      texto: 'Tomar foto',
                      tipo: TipoBoton.fantasma,
                      sm: true,
                      alTocar: () => _capturar(camara: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CazaBoton(
                      texto: 'Galería',
                      tipo: TipoBoton.fantasma,
                      sm: true,
                      alTocar: () => _capturar(camara: false),
                    ),
                  ),
                  if (_foto != null) ...[
                    const SizedBox(width: 8),
                    IconoMini(
                      icono: 'x',
                      etiqueta: 'Quitar foto',
                      alTocar: () => setState(() => _foto = null),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              const Text('ZONA', style: estiloEtiquetaReporte),
              const SizedBox(height: 6),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Caza.papel,
                  borderRadius: BorderRadius.circular(Caza.rSm),
                  border: Border.all(color: Caza.linea, width: 1.5),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const Key('zona-reporte'),
                    value: _zona,
                    isExpanded: true,
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    style: const TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 13.5,
                      color: Caza.tinta,
                    ),
                    items: [
                      for (final z in [
                        if (_posicion != null) zonaCercana,
                        ..._zonas,
                      ])
                        DropdownMenuItem(value: z, child: Text(z)),
                    ],
                    onChanged: (valor) {
                      if (valor == null) return;
                      setState(() {
                        _zona = valor;
                        // Una zona elegida a mano descarta la ubicación, para
                        // no guardar datos que se contradicen.
                        if (valor != zonaCercana) _posicion = null;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  CazaBoton(
                    texto: 'Usar mi ubicación',
                    tipo: TipoBoton.fantasma,
                    sm: true,
                    icono: Icons.my_location_rounded,
                    alTocar: _usarUbicacion,
                  ),
                  if (_posicion != null) ...[
                    const SizedBox(width: 10),
                    const Text(
                      'Ubicación lista.',
                      style: TextStyle(
                        fontFamily: Caza.ui,
                        fontSize: 10.5,
                        color: Caza.muted,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'DESCRIPCIÓN (OPCIONAL)',
                style: estiloEtiquetaReporte,
              ),
              const SizedBox(height: 6),
              CampoReporte(
                controlador: _descripcion,
                pista: 'Ej. Estaba en oferta en la caja',
                lineas: 2,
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
                texto: 'Guardar reporte',
                bloque: true,
                cargando: _cargando,
                alTocar: _guardar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _titulo = TextStyle(
  fontFamily: Caza.display,
  fontSize: 22,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.6,
  color: Caza.tinta,
);

const _nombre = TextStyle(
  fontFamily: Caza.ui,
  fontSize: 15,
  fontWeight: FontWeight.w600,
  height: 1.3,
  color: Caza.tinta,
);
