import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../capacidades/servicio_foto.dart';
import '../../capacidades/servicio_ubicacion.dart';
import '../../core/formato.dart';
import '../../core/validacion.dart';

/// Campos del reporte nuevo. No guarda estado propio: la página es dueña de
/// los controladores y decide qué hace cada botón.
class FormularioReporte extends StatelessWidget {
  const FormularioReporte({
    super.key,
    required this.producto,
    required this.tienda,
    required this.precio,
    required this.descripcion,
    required this.zonas,
    required this.posicion,
    required this.foto,
    required this.biometriaDisponible,
    required this.confirmado,
    required this.cargando,
    required this.error,
    required this.onEscanear,
    required this.onUbicacion,
    required this.onZona,
    required this.onCamara,
    required this.onGaleria,
    required this.onConfirmado,
    required this.onGuardar,
  });

  final TextEditingController producto;
  final TextEditingController tienda;
  final TextEditingController precio;
  final TextEditingController descripcion;
  final List<String> zonas;
  final PosicionAproximada? posicion;
  final FotoCapturada? foto;
  final bool biometriaDisponible;
  final bool confirmado;
  final bool cargando;
  final String? error;
  final VoidCallback onEscanear;
  final VoidCallback onUbicacion;
  final ValueChanged<String> onZona;
  final VoidCallback onCamara;
  final VoidCallback onGaleria;
  final ValueChanged<bool> onConfirmado;

  /// `null` desactiva el botón (cargando o correo sin verificar).
  final VoidCallback? onGuardar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final posicion = this.posicion;
    final foto = this.foto;
    final error = this.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nuevo reporte', style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              key: const Key('reporte-producto'),
              controller: producto,
              maxLength: LimitesApp.productoMax,
              inputFormatters: [
                LengthLimitingTextInputFormatter(LimitesApp.productoMax),
              ],
              decoration: InputDecoration(
                labelText: 'Producto',
                counterText: '',
                suffixIcon: IconButton(
                  key: const Key('reporte-escanear'),
                  tooltip: 'Escanear código (O2)',
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: onEscanear,
                ),
              ),
            ),
            TextField(
              key: const Key('reporte-tienda'),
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
              key: const Key('reporte-precio'),
              controller: precio,
              keyboardType: EntradaPrecio.teclado,
              inputFormatters: EntradaPrecio.formateadores,
              decoration: const InputDecoration(
                labelText: EntradaPrecio.etiqueta,
                hintText: EntradaPrecio.ejemplo,
              ),
            ),
            TextField(
              controller: descripcion,
              maxLength: LimitesApp.descripcionMax,
              inputFormatters: [
                LengthLimitingTextInputFormatter(LimitesApp.descripcionMax),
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
                  onPressed: onUbicacion,
                  child: const Text('Usar mi ubicación'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: const Key('reporte-zona'),
                    initialValue: zonas.first,
                    items: [
                      for (final zona in zonas)
                        DropdownMenuItem(value: zona, child: Text(zona)),
                    ],
                    onChanged: (valor) => onZona(valor ?? ''),
                    decoration: const InputDecoration(
                      labelText: 'Zona manual',
                    ),
                  ),
                ),
              ],
            ),
            if (posicion != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Ubicación aproximada: ${posicion.latitud.toStringAsFixed(3)}, ${posicion.longitud.toStringAsFixed(3)}',
                  style: tema.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                FilledButton.tonal(
                  key: const Key('reporte-camara'),
                  onPressed: onCamara,
                  child: const Text('Tomar foto'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('reporte-galeria'),
                  onPressed: onGaleria,
                  child: const Text('Elegir de galería'),
                ),
              ],
            ),
            if (foto != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(foto.ruta),
                    key: const Key('reporte-vista-previa'),
                    height: 120,
                    fit: BoxFit.cover,
                    semanticLabel: 'Vista previa de la foto del reporte',
                    errorBuilder: (context, error, stack) =>
                        const Text('No se pudo mostrar la vista previa.'),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            if (biometriaDisponible)
              const Text('Confirmación biométrica al guardar (O1).')
            else
              CheckboxListTile(
                key: const Key('reporte-confirmo'),
                value: confirmado,
                onChanged: (valor) => onConfirmado(valor ?? false),
                title: const Text(
                  'Confirmo que los datos del reporte son correctos',
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('reporte-guardar'),
              onPressed: onGuardar,
              child: cargando
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(),
                    )
                  : const Text('Guardar reporte'),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  error,
                  key: const Key('reporte-error'),
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
