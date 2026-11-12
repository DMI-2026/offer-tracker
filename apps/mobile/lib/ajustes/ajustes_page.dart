import 'package:flutter/material.dart';

import '../notificaciones/servicio_notificaciones.dart';
import 'ajustes_controller.dart';
import 'preferencias_ajustes.dart';
import 'servicio_permisos.dart';

class AjustesPage extends StatefulWidget {
  const AjustesPage({super.key, this.controller, this.notificaciones});

  final AjustesController? controller;
  final ServicioNotificaciones? notificaciones;

  @override
  State<AjustesPage> createState() => _AjustesPageState();
}

class _AjustesPageState extends State<AjustesPage> {
  late final AjustesController _controller;
  late final bool _propio;

  @override
  void initState() {
    super.initState();
    _propio = widget.controller == null;
    _controller = widget.controller ??
        AjustesController(
          notificaciones:
              widget.notificaciones ?? ServicioNotificacionesLocal(),
          permisos: ServicioPermisosDispositivo(),
          preferencias: PreferenciasAjustesLocales(),
        );
    _controller.cargar();
  }

  @override
  void dispose() {
    if (_propio) _controller.dispose();
    super.dispose();
  }

  Future<void> _cambiarRecordatorio(bool activo) async {
    if (activo &&
        _controller.estadoPermiso != EstadoPermisoNotificaciones.concedido) {
      final continuar = await _explicarPermiso();
      if (!continuar || !mounted) return;
    }

    final resultado = await _controller.cambiarRecordatorio(activo);
    if (!mounted) return;

    final mensaje = switch (resultado) {
      ResultadoRecordatorio.activado => 'Recordatorio activado.',
      ResultadoRecordatorio.desactivado => 'Recordatorio desactivado.',
      ResultadoRecordatorio.permisoDenegado =>
        'Sin permiso no podemos enviarte avisos. Puedes activarlo más tarde.',
      ResultadoRecordatorio.permisoDenegadoPermanentemente =>
        'El permiso está bloqueado. Ábrelo en los ajustes del sistema.',
      ResultadoRecordatorio.error =>
        'No se pudo programar el recordatorio. Inténtalo de nuevo.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  /// Explica qué se usa, para qué y qué pasa si se niega antes de pedirlo.
  Future<bool> _explicarPermiso() async {
    final bloqueado = _controller.estadoPermiso ==
        EstadoPermisoNotificaciones.denegadoPermanentemente;

    if (bloqueado) {
      final abrir = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Notificaciones bloqueadas'),
          content: const Text(
            'Las notificaciones están desactivadas para Cazaofertas en los '
            'ajustes del sistema. Si no las activas, seguimos comparando '
            'precios y puedes revisar tus alertas dentro de la app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Ahora no'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Abrir ajustes'),
            ),
          ],
        ),
      );
      if (abrir ?? false) {
        await _controller.abrirAjustesDelSistema();
      }
      return false;
    }

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Activar notificaciones'),
            content: const Text(
              'Usamos las notificaciones solo para avisarte cuando baje el '
              'precio de un producto que sigues. Si dices que no, puedes '
              'seguir buscando precios y ver tus alertas dentro de la app.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Ahora no'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Permitir'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _enviarPrueba() async {
    final enviado = await _controller.enviarRecordatorioPrueba();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            enviado
                ? 'Listo. El recordatorio llegará en 5 segundos.'
                : 'No se pudo programar el recordatorio.',
          ),
        ),
      );
  }

  void _mostrarAvisoPrivacidad() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aviso de privacidad'),
        content: const SingleChildScrollView(
          child: Text(
            'Cazaofertas usa tu correo y nombre para la cuenta; tus búsquedas '
            'para comparar precios; tus alertas y favoritos para tu cuenta; y '
            'solo si usas esas funciones, una foto o tu ubicación.\n\n'
            'No usamos los datos para publicidad ni los compartimos con '
            'terceros. Se conservan mientras exista tu cuenta y se eliminan al '
            'borrarla. La preferencia de recordatorios se guarda solo en tu '
            'teléfono.\n\n'
            'Puedes solicitar acceso, corrección o eliminación de tus datos en '
            'el correo del equipo. Aviso simplificado de la LFPDPPP.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  String get _textoEstado => switch (_controller.estadoPermiso) {
        EstadoPermisoNotificaciones.concedido => 'Permiso concedido.',
        EstadoPermisoNotificaciones.denegado =>
          'Permiso no concedido. Actívalo con el interruptor.',
        EstadoPermisoNotificaciones.denegadoPermanentemente =>
          'Permiso bloqueado en el sistema.',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (!_controller.cargado) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const _Seccion(titulo: 'Notificaciones'),
              SwitchListTile(
                value: _controller.recordatorioActivo,
                onChanged: _controller.cargando ? null : _cambiarRecordatorio,
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Recordatorio de precios'),
                subtitle: const Text(
                  'Te avisamos cada día a las 9:00 para revisar tus ofertas.',
                ),
              ),
              ListTile(
                dense: true,
                leading: Icon(
                  _controller.estadoPermiso ==
                          EstadoPermisoNotificaciones.concedido
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                ),
                title: Text(_textoEstado),
                trailing: _controller.estadoPermiso ==
                        EstadoPermisoNotificaciones.denegadoPermanentemente
                    ? TextButton(
                        onPressed: _controller.abrirAjustesDelSistema,
                        child: const Text('Abrir ajustes'),
                      )
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed:
                      _controller.recordatorioActivo && !_controller.cargando
                          ? _enviarPrueba
                          : null,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Enviar recordatorio de prueba'),
                ),
              ),
              const Divider(height: 32),
              const _Seccion(titulo: 'Privacidad y permisos'),
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Aviso de privacidad'),
                subtitle:
                    const Text('Qué datos usamos, para qué y cuánto tiempo'),
                onTap: _mostrarAvisoPrivacidad,
              ),
              ListTile(
                leading: const Icon(Icons.settings_applications_outlined),
                title: const Text('Permisos del sistema'),
                subtitle: const Text('Revisa o cambia los permisos de la app'),
                onTap: _controller.abrirAjustesDelSistema,
              ),
              const Divider(height: 32),
              const _Seccion(titulo: 'Acerca de'),
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Cazaofertas'),
                subtitle: Text('Versión 1.0.0 (1)'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        titulo,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(color: colores.primary),
      ),
    );
  }
}
