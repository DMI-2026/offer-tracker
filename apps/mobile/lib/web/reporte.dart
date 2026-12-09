// Reportar precio: mismo apartado que la web (foto + zona + precio).
// Al guardar escribe en Firestore reportes/{uid}_N, respetando las reglas.

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'datos.dart';
import 'identidad.dart';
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
  final _picker = ImagePicker();

  XFile? _foto;
  String _zona = _zonas.first;
  double? _latitud;
  double? _longitud;
  bool _cargando = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final mejor = widget.producto.mejor;
    _precio = TextEditingController(text: '${(mejor.precio / 100).round()}');
    _tienda = TextEditingController(
      text: TiendasDe.of(context).tiendas[mejor.t]?.nombre ?? '',
    );
    _pedirUbicacion();
  }

  @override
  void dispose() {
    _precio.dispose();
    _tienda.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  /// El permiso de ubicación se pide al abrir el reporte: sale el diálogo del
  /// sistema. Si se niega, queda la zona elegida.
  Future<void> _pedirUbicacion() async {
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        return;
      }
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (!mounted) return;
      setState(() {
        _latitud = double.parse(posicion.latitude.toStringAsFixed(3));
        _longitud = double.parse(posicion.longitude.toStringAsFixed(3));
      });
    } catch (_) {
      // Sin ubicación se usa la zona de la lista.
    }
  }

  Future<void> _tomarFoto(ImageSource origen) async {
    try {
      final foto = await _picker.pickImage(
        source: origen,
        maxWidth: 1024,
        imageQuality: 82,
      );
      if (foto != null) setState(() => _foto = foto);
    } catch (_) {
      setState(() => _error = 'No se pudo usar la cámara en este teléfono.');
    }
  }

  Future<String?> _siguienteRanura(String uid) async {
    final existentes = await FirebaseFirestore.instance
        .collection('reportes')
        .where('uid', isEqualTo: uid)
        .get();
    final usados = existentes.docs.map((doc) => doc.id).toSet();
    for (var i = 0; i < 100; i++) {
      final id = '${uid}_$i';
      if (!usados.contains(id)) return id;
    }
    return null;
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
    setState(() => _cargando = true);
    try {
      final id = await _siguienteRanura(sesion.id);
      if (id == null) {
        setState(() => _error = 'Alcanzaste el límite de 100 reportes.');
        return;
      }
      await FirebaseFirestore.instance.collection('reportes').doc(id).set({
        'uid': sesion.id,
        'producto': widget.producto.nombre.substring(
          0,
          widget.producto.nombre.length > 120
              ? 120
              : widget.producto.nombre.length,
        ),
        'tienda': _tienda.text.trim(),
        'precio_centavos': pesos * 100,
        'descripcion': _descripcion.text.trim(),
        'zona': _zona,
        'latitud': _latitud,
        'longitud': _longitud,
        'creado': DateTime.now().toIso8601String(),
      });
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList('cazaofertas.reportes') ?? <String>[];
      ids.insert(0, id);
      await prefs.setStringList('cazaofertas.reportes', ids);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reporte guardado.'),
          backgroundColor: Caza.tinta,
        ),
      );
    } catch (e) {
      setState(
        () => _error = sesion.correoVerificado
            ? 'No se pudo guardar. Revisa tu conexión.'
            : 'Verifica tu correo para poder reportar.',
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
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
                      child: Text('Reportar precio', style: _titulo)),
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
              const Text('PRECIO QUE VISTE', style: _etiqueta),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                      child:
                          _campo(_precio, 'Precio en pesos', numerico: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _campo(_tienda, 'Tienda')),
                ],
              ),
              const SizedBox(height: 14),
              const Text('FOTO DEL PRODUCTO (OPCIONAL)', style: _etiqueta),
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
                    ? const Icon(Icons.photo_camera_outlined,
                        color: Caza.muted, size: 26)
                    : Image.file(File(_foto!.path), fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: CazaBoton(
                      texto: 'Tomar foto',
                      tipo: TipoBoton.fantasma,
                      sm: true,
                      alTocar: () => _tomarFoto(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CazaBoton(
                      texto: 'Galería',
                      tipo: TipoBoton.fantasma,
                      sm: true,
                      alTocar: () => _tomarFoto(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('ZONA', style: _etiqueta),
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
                    value: _zona,
                    isExpanded: true,
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    style: const TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 13.5,
                      color: Caza.tinta,
                    ),
                    items: [
                      for (final z in _zonas)
                        DropdownMenuItem(value: z, child: Text(z)),
                    ],
                    onChanged: (valor) {
                      if (valor != null) setState(() => _zona = valor);
                    },
                  ),
                ),
              ),
              if (_latitud != null) ...[
                const SizedBox(height: 6),
                const Text(
                  'Ubicación lista.',
                  style: TextStyle(
                      fontFamily: Caza.ui, fontSize: 10.5, color: Caza.muted),
                ),
              ],
              const SizedBox(height: 14),
              const Text('DESCRIPCIÓN (OPCIONAL)', style: _etiqueta),
              const SizedBox(height: 6),
              _campo(_descripcion, 'Ej. Estaba en oferta en la caja',
                  lineas: 2),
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

  Widget _campo(
    TextEditingController controlador,
    String pista, {
    bool numerico = false,
    int lineas = 1,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: lineas > 1 ? 64 : 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Caza.papel,
        borderRadius: BorderRadius.circular(Caza.rSm),
        border: Border.all(color: Caza.linea, width: 1.5),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: controlador,
        maxLines: lineas,
        keyboardType: numerico ? TextInputType.number : TextInputType.text,
        style: const TextStyle(
            fontFamily: Caza.ui, fontSize: 13.5, color: Caza.tinta),
        decoration:
            InputDecoration(hintText: pista, contentPadding: EdgeInsets.zero),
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

const _etiqueta = TextStyle(
  fontFamily: Caza.ui,
  fontSize: 10,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.3,
  color: Caza.muted,
);
