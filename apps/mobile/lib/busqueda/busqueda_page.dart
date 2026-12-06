import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'busqueda_controller.dart';
import 'repositorio_productos.dart';
import 'servicio_cercania.dart';
import 'servicio_conectividad.dart';
import 'servicio_voz.dart';
import '../core/validacion.dart';
import '../favoritos/favoritos_controller.dart';
import 'widgets/aviso_offline.dart';
import 'widgets/cargando_ofertas.dart';
import 'widgets/estado_mensaje.dart';
import 'widgets/lista_ofertas.dart';
import 'widgets/sugerencias_busqueda.dart';

class BusquedaPage extends StatefulWidget {
  const BusquedaPage({
    super.key,
    required this.repositorio,
    this.conectividad,
    this.servicioVoz,
    this.cercania,
    this.favoritos,
    this.consultaInicial,
    this.versionConsulta = 0,
  });

  final RepositorioProductos repositorio;
  final ServicioConectividad? conectividad;
  final ServicioVoz? servicioVoz;
  final ServicioCercania? cercania;
  final FavoritosController? favoritos;
  final String? consultaInicial;
  final int versionConsulta;

  @override
  State<BusquedaPage> createState() => _BusquedaPageState();
}

class _BusquedaPageState extends State<BusquedaPage> {
  final _texto = TextEditingController();
  late final BusquedaController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BusquedaController(
      repositorio: widget.repositorio,
      conectividad: widget.conectividad,
      consultaInicial: widget.consultaInicial,
    );
    _controller.addListener(_alCambiar);
    if (_controller.consulta.isNotEmpty) {
      _texto.text = _controller.consulta;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _buscar();
      });
    }
  }

  @override
  void didUpdateWidget(covariant BusquedaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nueva = widget.consultaInicial?.trim() ?? '';
    if (nueva.isNotEmpty &&
        widget.versionConsulta != oldWidget.versionConsulta) {
      _controller.actualizarConsultaExterna(nueva);
      _texto.text = _controller.consulta;
      _buscar();
    }
  }

  void _aplicarSugerencia(String sugerencia) {
    _texto.text = sugerencia;
    _controller.aplicarSugerencia(sugerencia);
  }

  void _editar(String valor) {
    final consulta = _controller.editar(valor);
    if (consulta != valor) {
      _texto.text = consulta;
      _texto.selection = TextSelection.collapsed(offset: consulta.length);
    }
  }

  Future<void> _buscar() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await _controller.buscar();
  }

  Future<void> _escuchar() async {
    final voz = widget.servicioVoz;
    if (voz == null) return;
    final texto = await voz.escuchar();
    if (texto == null || texto.isEmpty || !mounted) return;
    final limpio = Validadores.recortar(texto, LimitesApp.busquedaMax);
    _texto.text = limpio;
    _controller.aplicarSugerencia(limpio);
  }

  void _limpiar() {
    _texto.clear();
    _controller.limpiar();
  }

  void _mostrarOrden() {
    const opciones = [
      (
        OrdenOfertas.menorPrecio,
        'Menor precio primero',
        Icons.trending_down_rounded,
      ),
      (
        OrdenOfertas.mayorPrecio,
        'Mayor precio primero',
        Icons.trending_up_rounded,
      ),
      (
        OrdenOfertas.tiendaAZ,
        'Tienda (A–Z)',
        Icons.sort_by_alpha_rounded,
      ),
    ];
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  'Ordenar resultados',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final (opcion, etiqueta, icono) in opciones)
                ListTile(
                  leading: Icon(icono),
                  title: Text(etiqueta),
                  trailing: _controller.orden == opcion
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    _controller.cambiarOrden(opcion);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _alCambiar() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_alCambiar);
    _controller.dispose();
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscar'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              key: const Key('buscar-ordenar'),
              tooltip: 'Filtros',
              onPressed: _mostrarOrden,
              icon: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Compara sin perder tiempo.',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 7),
              const Text(
                'Escribe un producto y ordenamos las ofertas por precio.',
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _texto,
                maxLength: LimitesApp.busquedaMax,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(LimitesApp.busquedaMax),
                ],
                decoration: InputDecoration(
                  hintText: 'Audífonos, celular, monitor…',
                  counterText: '',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.servicioVoz != null)
                        IconButton(
                          key: const Key('buscar-voz'),
                          tooltip: 'Buscar con la voz',
                          onPressed: _escuchar,
                          icon: const Icon(Icons.mic_rounded),
                        ),
                      if (_controller.consulta.isNotEmpty)
                        IconButton(
                          tooltip: 'Limpiar búsqueda',
                          onPressed: _limpiar,
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                ),
                textInputAction: TextInputAction.search,
                onChanged: _editar,
                onSubmitted: (_) => _buscar(),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, .025),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: _contenido(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contenido() {
    if (_controller.consulta.isEmpty) {
      return SugerenciasBusqueda(
        key: const ValueKey('sugerencias'),
        onSeleccionar: _aplicarSugerencia,
      );
    }
    return FutureBuilder<List<Oferta>>(
      key: ValueKey('$_controller.consulta-${_controller.orden.name}'),
      future: _controller.resultados,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const CargandoOfertas();
        }
        if (estado.hasError) {
          final guardadas = _controller.cacheDe(_controller.consulta);
          if (guardadas != null) {
            return Column(
              children: [
                AvisoOffline(alTocar: _buscar),
                Expanded(
                  child: ListaOfertas(
                    consulta: _controller.consulta,
                    ofertas: _controller.ordenar(guardadas),
                    alActualizar: _buscar,
                    cercania: widget.cercania,
                    favoritos: widget.favoritos,
                  ),
                ),
              ],
            );
          }
          return EstadoMensaje(
            icono: Icons.cloud_off_rounded,
            titulo: 'No pudimos buscar ahora',
            detalle: 'Revisa tu conexión y vuelve a intentarlo.',
            accion: 'Reintentar',
            alTocar: _buscar,
          );
        }
        final ofertas = _controller.ordenar(estado.requireData);
        if (ofertas.isEmpty) {
          return const EstadoMensaje(
            icono: Icons.search_off_rounded,
            titulo: 'Sin ofertas para este producto.',
            detalle: 'Prueba con un nombre más corto o revisa la escritura.',
          );
        }
        final lista = ListaOfertas(
          consulta: _controller.consulta,
          ofertas: ofertas,
          alActualizar: _buscar,
          cercania: widget.cercania,
          favoritos: widget.favoritos,
        );
        if (!_controller.modoOffline) return lista;
        return Column(
          children: [
            AvisoOffline(alTocar: _buscar),
            Expanded(child: lista),
          ],
        );
      },
    );
  }
}
