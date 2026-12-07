import 'package:flutter/material.dart';

import '../diseno/tema_app.dart';
import '../notificaciones/dialogo_avisos.dart';
import '../notificaciones/servicio_avisos_push.dart';
import '../notificaciones/servicio_notificaciones.dart';
import 'ajustes_controller.dart';
import 'preferencias_ajustes.dart';
import 'servicio_permisos.dart';

class AjustesPage extends StatefulWidget {
  const AjustesPage({
    super.key,
    this.controller,
    this.notificaciones,
    this.avisos,
  });

  final AjustesController? controller;
  final ServicioNotificaciones? notificaciones;

  /// Avisos push de alertas (FCM); null en web o si no están disponibles.
  final ServicioAvisosPush? avisos;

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
        'Sin permiso no podemos enviarte el recordatorio. Puedes activarlo más tarde.',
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
              'Usamos las notificaciones para el recordatorio diario de las '
              '9:00 y, si los activas, para los avisos de precio de tus '
              'alertas. Si dices que no, puedes seguir buscando precios y ver '
              'tus alertas dentro de la app.',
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

  Future<void> _cambiarAvisos(bool activo) async {
    final avisos = widget.avisos;
    if (avisos == null) return;
    if (!activo) {
      await avisos.desactivar();
      if (!mounted) return;
      _mostrarMensaje('Avisos de precio desactivados.');
      return;
    }
    final activos = await pedirAvisosExplicado(context, avisos);
    if (!mounted) return;
    _mostrarMensaje(
      activos
          ? 'Avisos de precio activados.'
          : 'No se activaron los avisos de precio.',
    );
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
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
            'solo si usas esas funciones, tu ubicación aproximada y una foto '
            'que se queda en tu teléfono (no se sube a ningún servidor).\n\n'
            'No usamos los datos para publicidad ni los compartimos con '
            'terceros. Se conservan mientras exista tu cuenta y se eliminan al '
            'borrarla. La preferencia de recordatorios se guarda solo en tu '
            'teléfono. Si activas los avisos de precio, guardamos en tu '
            'cuenta el token de notificaciones de este teléfono solo para '
            'enviártelos; se borra al cerrar sesión o al desactivarlos.\n\n'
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const _PerfilCard(),
              const SizedBox(height: 24),
              const _Seccion(titulo: 'Notificaciones'),
              _GrupoAjustes(
                children: [
                  if (widget.avisos != null) ...[
                    ListenableBuilder(
                      listenable: widget.avisos!,
                      builder: (context, _) => SwitchListTile(
                        key: const Key('ajustes-avisos-precio'),
                        value: widget.avisos!.activos,
                        onChanged: _cambiarAvisos,
                        secondary: const _IconoAjuste(
                          icono: Icons.notifications_active_outlined,
                          color: ColoresApp.lima,
                        ),
                        title: const Text('Avisos de precio'),
                        subtitle: const Text(
                          'Cuando una oferta del día con tu búsqueda en el '
                          'título llega a tu precio objetivo (revisamos cada '
                          '30 min)',
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 76),
                  ],
                  SwitchListTile(
                    value: _controller.recordatorioActivo,
                    onChanged:
                        _controller.cargando ? null : _cambiarRecordatorio,
                    secondary: const _IconoAjuste(
                      icono: Icons.notifications_outlined,
                      color: Color(0xFFE8E1FF),
                    ),
                    title: const Text('Recordatorio de precios'),
                    subtitle: const Text(
                      'Recordatorio local todos los días a las 9:00',
                    ),
                  ),
                  const Divider(height: 1, indent: 76),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      _controller.estadoPermiso ==
                              EstadoPermisoNotificaciones.concedido
                          ? Icons.check_circle_outline
                          : Icons.info_outline,
                      color: ColoresApp.verdeOscuro,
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: OutlinedButton.icon(
                      onPressed: _controller.recordatorioActivo &&
                              !_controller.cargando
                          ? _enviarPrueba
                          : null,
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Enviar recordatorio de prueba'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const _Seccion(titulo: 'Privacidad y permisos'),
              _GrupoAjustes(
                children: [
                  ListTile(
                    leading: const _IconoAjuste(
                      icono: Icons.shield_outlined,
                      color: Color(0xFFDDF4EF),
                    ),
                    title: const Text('Aviso de privacidad'),
                    subtitle: const Text('Datos, finalidad y conservación'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _mostrarAvisoPrivacidad,
                  ),
                  const Divider(height: 1, indent: 76),
                  ListTile(
                    leading: const _IconoAjuste(
                      icono: Icons.settings_applications_outlined,
                      color: Color(0xFFFFE8CE),
                    ),
                    title: const Text('Permisos del sistema'),
                    subtitle: const Text('Revisa los accesos de la app'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _controller.abrirAjustesDelSistema,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const _Seccion(titulo: 'Acerca de'),
              const _GrupoAjustes(
                children: [
                  ListTile(
                    leading: _IconoAjuste(
                      icono: Icons.local_offer_outlined,
                      color: ColoresApp.lima,
                    ),
                    title: Text('Cazaofertas'),
                    subtitle: Text('Versión 1.0.0 (1)'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PerfilCard extends StatelessWidget {
  const _PerfilCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ColoresApp.tinta,
        borderRadius: BorderRadius.circular(28),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 29,
            backgroundColor: ColoresApp.lima,
            child: Text(
              'CA',
              style: TextStyle(
                color: ColoresApp.tinta,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tu espacio de ahorro',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Configura avisos y privacidad',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          Icon(Icons.edit_outlined, color: Colors.white70),
        ],
      ),
    );
  }
}

class _GrupoAjustes extends StatelessWidget {
  const _GrupoAjustes({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(child: Column(children: children));
  }
}

class _IconoAjuste extends StatelessWidget {
  const _IconoAjuste({required this.icono, required this.color});
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icono, color: ColoresApp.tinta, size: 21),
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
