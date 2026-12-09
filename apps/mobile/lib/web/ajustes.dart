// Ajustes y privacidad dentro de Cuenta, con el mismo contenido que la web.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ajustes/ajustes_controller.dart';
import '../ajustes/servicio_permisos.dart';
import '../diseno/dialogo_confirmacion.dart';
import 'identidad.dart';
import 'servicios.dart';
import 'ui.dart';

/// Texto de propósito de «Activar notificaciones» (docs/permisos.md §2).
const textoPropositoRecordatorio =
    'Usamos las notificaciones para el recordatorio diario de las 9:00 y, si '
    'los activas, para los avisos de precio de tus alertas. Si dices que no, '
    'puedes seguir buscando precios y ver tus alertas dentro de la app.';

class BloqueAjustes extends StatefulWidget {
  const BloqueAjustes({super.key});

  @override
  State<BloqueAjustes> createState() => _BloqueAjustesState();
}

class _BloqueAjustesState extends State<BloqueAjustes> {
  AjustesController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final servicios = ServiciosDeWeb.of(context);
    _controller = AjustesController(
      notificaciones: servicios.notificaciones,
      permisos: servicios.permisos,
      preferencias: servicios.preferencias,
    )..cargar();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(texto), backgroundColor: Caza.tinta));
  }

  /// P3: el permiso se explica antes de pedirlo; si está bloqueado en el
  /// sistema, se ofrece ir a Ajustes y la app sigue funcionando sin él.
  Future<void> _cambiarRecordatorio(bool activar) async {
    final c = _controller!;
    if (activar && c.estadoPermiso != EstadoPermisoNotificaciones.concedido) {
      final bloqueado = c.estadoPermiso ==
          EstadoPermisoNotificaciones.denegadoPermanentemente;
      final sigue = await confirmar(
        context,
        titulo:
            bloqueado ? 'Notificaciones bloqueadas' : 'Activar notificaciones',
        mensaje: bloqueado
            ? 'Las notificaciones están bloqueadas para Cazaofertas en los '
                'ajustes del sistema. Actívalas ahí para recibir el '
                'recordatorio; mientras tanto puedes seguir buscando precios '
                'y revisar tus alertas dentro de la app.'
            : textoPropositoRecordatorio,
        cancelar: 'Ahora no',
        aceptar: bloqueado ? 'Abrir ajustes' : 'Permitir',
      );
      if (!sigue || !mounted) return;
      if (bloqueado) {
        await c.abrirAjustesDelSistema();
        return;
      }
    }
    final resultado = await c.cambiarRecordatorio(activar);
    if (!mounted) return;
    switch (resultado) {
      case ResultadoRecordatorio.activado:
        _aviso('Recordatorio diario activado a las 9:00.');
      case ResultadoRecordatorio.desactivado:
        _aviso('Recordatorio desactivado.');
      case ResultadoRecordatorio.permisoDenegado:
        _aviso(
          'Sin el permiso no podemos enviarte el recordatorio. Puedes '
          'activarlo más tarde; mientras tanto revisa tus alertas en la app.',
        );
      case ResultadoRecordatorio.permisoDenegadoPermanentemente:
        final abrir = await confirmar(
          context,
          titulo: 'Permiso bloqueado',
          mensaje: 'Las notificaciones están bloqueadas. Ve a Ajustes del '
              'sistema para habilitarlas; mientras tanto puedes seguir '
              'usando la app sin el recordatorio.',
          cancelar: 'Continuar sin',
          aceptar: 'Abrir ajustes',
        );
        if (abrir) await c.abrirAjustesDelSistema();
      case ResultadoRecordatorio.error:
        _aviso('No se pudo programar el recordatorio. Inténtalo de nuevo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(0, 18, 0, 6),
          child: Text('AJUSTES Y PRIVACIDAD', style: Caza.seccion),
        ),
        ListenableBuilder(
          listenable: _controller!,
          builder: (context, _) {
            final c = _controller!;
            final bloqueado = c.estadoPermiso ==
                EstadoPermisoNotificaciones.denegadoPermanentemente;
            return _fila(
              icono: 'bell',
              titulo: 'Recordatorio diario',
              detalle: bloqueado
                  ? 'Las notificaciones están bloqueadas en el sistema: toca el interruptor para ir a Ajustes. Sin ellas la app sigue igual.'
                  : 'Un aviso local todos los días a las 9:00 para revisar '
                      'las ofertas. Lo pides tú y puedes apagarlo.',
              accion: Interruptor(
                activo: c.recordatorioActivo,
                alTocar: () {
                  if (!c.cargando) {
                    _cambiarRecordatorio(!c.recordatorioActivo);
                  }
                },
              ),
            );
          },
        ),
        _fila(
          icono: 'privacidad',
          titulo: 'Permisos',
          detalle:
              'La app los pide cuando los usas: cámara al reportar, ubicación al reportar, avisos al crear una alerta o activar el recordatorio, y micrófono al buscar por voz.',
        ),
        FutureBuilder<List<String>>(
          future: SharedPreferences.getInstance().then(
              (p) => p.getStringList('cazaofertas.reportes') ?? <String>[]),
          builder: (context, snapshot) {
            final total = snapshot.data?.length ?? 0;
            return _fila(
              icono: 'reporte',
              titulo: 'Mis reportes',
              detalle: total == 0
                  ? 'Aún no reportas precios. Se hace desde la ficha de un producto.'
                  : '$total guardados en tu cuenta.',
            );
          },
        ),
        _fila(
          icono: 'privacidad',
          titulo: 'Inventario de datos',
          detalle:
              'Correo y nombre para tu cuenta; foto, zona y precio solo en tu reporte; nada de anuncios ni rastreo.',
        ),
        _fila(
          icono: 'documento',
          titulo: 'Aviso de privacidad',
          detalle: 'Simplificado y con la fuente de las ofertas.',
          accion: TextButton(
            onPressed: () => launchUrl(
              Uri.parse('https://dmi-2026.github.io/offer-tracker/legal.html'),
              mode: LaunchMode.externalApplication,
            ),
            child: const Text(
              'Ver',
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
    );
  }

  Widget _fila({
    required String icono,
    required String titulo,
    required String detalle,
    Widget? accion,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Caza.linea)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Caza.arena,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(iconoDe(icono), size: 17, color: Caza.tinta),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Caza.tinta,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detalle,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 10.5,
                    height: 1.4,
                    color: Caza.muted,
                  ),
                ),
              ],
            ),
          ),
          if (accion != null) accion,
        ],
      ),
    );
  }
}
