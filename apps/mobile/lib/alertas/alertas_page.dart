import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/formato.dart';
import '../core/registro.dart';
import '../core/validacion.dart';
import '../diseno/tema_app.dart';
import '../reportes/widgets/aviso_verificar_correo.dart';
import '../notificaciones/dialogo_avisos.dart';
import '../notificaciones/servicio_avisos_push.dart';
import 'alerta_guardada.dart';
import 'alertas_controller.dart';
import 'dialogo_alerta.dart';
import 'repositorio_alertas.dart';

/// Búsquedas guardadas y alertas de precio con alta, edición, pausa y baja en
/// la nube, restringidas al usuario autenticado.
class AlertasPage extends StatefulWidget {
  const AlertasPage({
    super.key,
    required this.uid,
    this.controller,
    this.repositorio,
    this.correoVerificado = true,
    this.correo = '',
    this.onReenviarVerificacion,
    this.onComprobarVerificacion,
    this.avisos,
  });

  final String uid;

  /// Correo de la sesión, para el aviso de verificación.
  final String correo;
  final Future<String> Function()? onReenviarVerificacion;
  final Future<String> Function()? onComprobarVerificacion;

  /// Las reglas exigen correo verificado para crear o editar alertas.
  final bool correoVerificado;
  final AlertasController? controller;

  /// Repositorio del controlador propio; por defecto, Firestore.
  final RepositorioAlertas? repositorio;

  /// Avisos push (FCM); null en web o en pruebas que no los usan.
  final ServicioAvisosPush? avisos;

  @override
  State<AlertasPage> createState() => _AlertasPageState();
}

class _AlertasPageState extends State<AlertasPage> {
  late final AlertasController _controller;
  late final bool _propio;
  bool _verificando = false;

  @override
  void initState() {
    super.initState();
    _propio = widget.controller == null;
    _controller = widget.controller ??
        AlertasController(
          repositorio: widget.repositorio ?? FirestoreAlertasRepository(),
          uid: widget.uid,
          correoVerificado: widget.correoVerificado,
        );
    _controller.correoVerificado = widget.correoVerificado;
    _controller.cargar();
  }

  @override
  void didUpdateWidget(AlertasPage anterior) {
    super.didUpdateWidget(anterior);
    // Tras «Ya lo verifiqué» en Reportes la sesión cambia sin recrear la página.
    _controller.correoVerificado = widget.correoVerificado;
  }

  @override
  void dispose() {
    if (_propio) _controller.dispose();
    super.dispose();
  }

  String _pesos(int centavos) => FormatoPrecio.pesos(centavos);

  Future<void> _formulario({AlertaGuardada? alerta}) async {
    final datos = await DialogoAlerta.mostrar(context, alerta: alerta);
    if (datos == null || !mounted) return;
    final error = AlertasController.validar(
      termino: datos.termino,
      precio: datos.precio,
    );
    final centavos = Validadores.precioDesdeTexto(datos.precio);
    if (error.isNotEmpty || centavos == null) {
      _aviso(error.isEmpty ? Validadores.mensajePrecioTexto : error);
      return;
    }
    final ok = alerta == null
        ? await _controller.crear(
            termino: datos.termino,
            objetivoCentavos: centavos,
          )
        : await _controller.actualizar(
            alerta.copiarCon(
              termino: datos.termino,
              objetivoCentavos: centavos,
            ),
          );
    HapticFeedback.selectionClick();
    if (!mounted) return;
    _aviso(ok ? 'Alerta guardada.' : 'No se pudo guardar.');
    // Al crear una alerta (no al editarla) se ofrece activar los avisos, una
    // vez por sesión y explicando antes de pedir el permiso.
    final avisos = widget.avisos;
    if (ok && alerta == null && avisos != null && avisos.debeOfrecer) {
      avisos.marcarOfrecido();
      await _activarAvisos();
    }
  }

  Future<void> _activarAvisos() async {
    final avisos = widget.avisos;
    if (avisos == null) return;
    final activos = await pedirAvisosExplicado(context, avisos);
    if (!mounted) return;
    _aviso(
      activos
          ? 'Avisos de precio activados.'
          : 'Sin avisos: revisa tus alertas aquí cuando quieras.',
    );
  }

  Future<void> _borrar(AlertaGuardada alerta) async {
    final confirmo = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar alerta?'),
        content: Text('Se borrará "${alerta.termino}".'),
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
    final ok = await _controller.borrar(alerta.id);
    if (mounted) _aviso(ok ? 'Alerta borrada.' : 'No se pudo borrar.');
  }

  /// Envuelve una acción de verificación de correo; `null` si no hay acción.
  VoidCallback? _accionVerificacion(Future<String> Function()? accion) {
    if (accion == null) return null;
    return () async {
      if (_verificando) return;
      setState(() => _verificando = true);
      var mensaje = 'No pudimos completar la operación. Intenta de nuevo.';
      try {
        mensaje = await accion();
      } catch (error) {
        registrarFallo('Verificación de correo falló', error);
      } finally {
        if (mounted) setState(() => _verificando = false);
      }
      if (mounted) _aviso(mensaje);
    };
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      // Sin correo verificado las reglas rechazan crear alertas: el botón se
      // desactiva y el aviso explica por qué (#108).
      floatingActionButton: FloatingActionButton(
        key: const Key('alerta-nueva'),
        tooltip: widget.correoVerificado
            ? 'Nueva alerta'
            : 'Verifica tu correo para crear alertas',
        onPressed: widget.correoVerificado ? () => _formulario() : null,
        backgroundColor: widget.correoVerificado
            ? null
            : Theme.of(context).disabledColor.withValues(alpha: .12),
        foregroundColor:
            widget.correoVerificado ? null : Theme.of(context).disabledColor,
        child: const Icon(Icons.add_rounded),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final activas = _controller.alertas.where((a) => a.activa).length;
          // Lista perezosa: solo se construyen las tarjetas visibles.
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                sliver: SliverList.list(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activas == 1
                                      ? '1 alerta activa'
                                      : '$activas alertas activas',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Cada 30 minutos revisamos las ofertas del '
                                  'día y te avisamos si una con tu búsqueda en '
                                  'el título llega a tu precio objetivo.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          const CircleAvatar(
                            radius: 28,
                            backgroundColor: ColoresApp.lima,
                            child: Icon(
                              Icons.notifications_active_rounded,
                              color: ColoresApp.tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.correoVerificado) ...[
                      const SizedBox(height: 16),
                      AvisoVerificarCorreo(
                        correo: widget.correo,
                        objeto: 'alertas',
                        verificando: _verificando,
                        onComprobar: _accionVerificacion(
                          widget.onComprobarVerificacion,
                        ),
                        onReenviar: _accionVerificacion(
                          widget.onReenviarVerificacion,
                        ),
                      ),
                    ],
                    if (widget.avisos != null)
                      ListenableBuilder(
                        listenable: widget.avisos!,
                        builder: (context, _) => widget.avisos!.activos
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: OutlinedButton.icon(
                                  key: const Key('alertas-activar-avisos'),
                                  onPressed: _activarAvisos,
                                  icon: const Icon(
                                    Icons.notifications_active_outlined,
                                  ),
                                  label: const Text('Activar avisos de precio'),
                                ),
                              ),
                      ),
                    const SizedBox(height: 26),
                    Text('Siguiendo',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 14),
                    if (_controller.cargando && _controller.alertas.isEmpty)
                      const Center(child: CircularProgressIndicator())
                    else if (_controller.error != null &&
                        _controller.alertas.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.cloud_off_rounded,
                              size: 38,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _controller.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              key: const Key('alertas-reintentar'),
                              onPressed: _controller.cargar,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    else if (_controller.alertas.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('Aún no tienes alertas. Usa el botón +.'),
                        ),
                      )
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: _controller.alertas.length,
                  itemBuilder: (context, indice) {
                    final alerta = _controller.alertas[indice];
                    return Card(
                      key: Key('alerta-${alerta.id}'),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    alerta.termino,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Switch(
                                  key: Key('alerta-activa-${alerta.id}'),
                                  value: alerta.activa,
                                  onChanged: (valor) async {
                                    final ok = await _controller.actualizar(
                                      alerta.copiarCon(activa: valor),
                                    );
                                    if (!mounted) return;
                                    if (!ok) {
                                      _aviso(
                                        _controller.error ??
                                            'No se pudo actualizar la alerta.',
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  key: Key('alerta-editar-${alerta.id}'),
                                  tooltip: 'Editar',
                                  onPressed: () => _formulario(alerta: alerta),
                                  icon: const Icon(Icons.edit_rounded),
                                ),
                                IconButton(
                                  key: Key('alerta-borrar-${alerta.id}'),
                                  tooltip: 'Borrar',
                                  onPressed: () => _borrar(alerta),
                                  icon:
                                      const Icon(Icons.delete_outline_rounded),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                                'Objetivo: ${_pesos(alerta.objetivoCentavos)}'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                sliver: SliverList.list(
                  children: [
                    if (_controller.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _controller.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
