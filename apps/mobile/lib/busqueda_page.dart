import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'busqueda/repositorio_productos.dart';
import 'busqueda/repositorio_productos_con_cache.dart';
import 'busqueda/servicio_cercania.dart';
import 'busqueda/servicio_conectividad.dart';
import 'busqueda/servicio_voz.dart';
import 'core/validacion.dart';
import 'diseno/tema_app.dart';
import 'favoritos/favoritos_controller.dart';
import 'ficha/detalle_oferta_page.dart';

enum _OrdenOfertas { menorPrecio, mayorPrecio, tiendaAZ }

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
  Timer? _espera;
  String _consulta = '';
  Future<List<Oferta>>? _resultados;
  bool _modoOffline = false;
  _OrdenOfertas _orden = _OrdenOfertas.menorPrecio;

  @override
  void initState() {
    super.initState();
    final inicial = widget.consultaInicial?.trim() ?? '';
    if (inicial.isNotEmpty) {
      _texto.text = inicial;
      _consulta = inicial;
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
      _texto.text = nueva;
      _consulta = nueva;
      _buscar();
    }
  }

  void _aplicarSugerencia(String sugerencia) {
    _espera?.cancel();
    _texto.text = sugerencia;
    setState(() {
      _consulta = sugerencia.trim();
    });
    _buscar();
  }

  void _editar(String valor) {
    final consulta = Validadores.recortar(valor, LimitesApp.busquedaMax);
    if (consulta != valor) _texto.text = consulta;
    _texto.selection = TextSelection.collapsed(offset: consulta.length);
    if (consulta == _consulta) return;
    _espera?.cancel();
    setState(() {
      _consulta = consulta;
      _resultados = null;
    });
    if (consulta.isNotEmpty) {
      _espera = Timer(const Duration(milliseconds: 350), _buscar);
    }
  }

  RepositorioProductosConCache? get _cache =>
      widget.repositorio is RepositorioProductosConCache
          ? widget.repositorio as RepositorioProductosConCache
          : null;

  Future<void> _buscar() async {
    _espera?.cancel();
    if (_consulta.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (mounted) setState(() => _modoOffline = false);

    final conectividad = widget.conectividad;
    if (conectividad != null && !await conectividad.hayConexion()) {
      if (!mounted) return;
      final guardadas = _cache?.obtenerCache(_consulta);
      if (guardadas != null) {
        setState(() {
          _modoOffline = true;
          _resultados = Future<List<Oferta>>.value(guardadas);
        });
        return;
      }
    }

    setState(() {
      _resultados = widget.repositorio.buscar(_consulta);
    });
  }

  Future<void> _escuchar() async {
    final voz = widget.servicioVoz;
    if (voz == null) return;
    final texto = await voz.escuchar();
    if (texto == null || texto.isEmpty || !mounted) return;
    final limpio = Validadores.recortar(texto, LimitesApp.busquedaMax);
    _texto.text = limpio;
    _editar(limpio);
  }

  void _limpiar() {
    _espera?.cancel();
    _texto.clear();
    setState(() {
      _consulta = '';
      _resultados = null;
    });
  }

  void _mostrarOrden() {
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
              for (final (opcion, etiqueta, icono) in const [
                (
                  _OrdenOfertas.menorPrecio,
                  'Menor precio primero',
                  Icons.trending_down_rounded,
                ),
                (
                  _OrdenOfertas.mayorPrecio,
                  'Mayor precio primero',
                  Icons.trending_up_rounded,
                ),
                (
                  _OrdenOfertas.tiendaAZ,
                  'Tienda (A–Z)',
                  Icons.sort_by_alpha_rounded,
                ),
              ])
                ListTile(
                  leading: Icon(icono),
                  title: Text(etiqueta),
                  trailing: _orden == opcion
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    setState(() => _orden = opcion);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Oferta> _ordenar(List<Oferta> originales) {
    final copia = List<Oferta>.of(originales);
    switch (_orden) {
      case _OrdenOfertas.menorPrecio:
        copia.sort((a, b) => a.precioCentavos.compareTo(b.precioCentavos));
      case _OrdenOfertas.mayorPrecio:
        copia.sort((a, b) => b.precioCentavos.compareTo(a.precioCentavos));
      case _OrdenOfertas.tiendaAZ:
        copia.sort((a, b) => a.tienda.compareTo(b.tienda));
    }
    return copia;
  }

  @override
  void dispose() {
    _espera?.cancel();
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
                      if (_consulta.isNotEmpty)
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
    if (_consulta.isEmpty) {
      return _Sugerencias(
        key: const ValueKey('sugerencias'),
        onSeleccionar: _aplicarSugerencia,
      );
    }
    return FutureBuilder<List<Oferta>>(
      key: ValueKey('$_consulta-${_orden.name}'),
      future: _resultados,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const _Cargando();
        }
        if (estado.hasError) {
          final guardadas = _cache?.obtenerCache(_consulta);
          if (guardadas != null) {
            return Column(
              children: [
                _AvisoOffline(alTocar: _buscar),
                Expanded(
                  child: _ListaOfertas(
                    consulta: _consulta,
                    ofertas: _ordenar(guardadas),
                    alActualizar: _buscar,
                    cercania: widget.cercania,
                    favoritos: widget.favoritos,
                  ),
                ),
              ],
            );
          }
          return _EstadoMensaje(
            icono: Icons.cloud_off_rounded,
            titulo: 'No pudimos buscar ahora',
            detalle: 'Revisa tu conexión y vuelve a intentarlo.',
            accion: 'Reintentar',
            alTocar: _buscar,
          );
        }
        final ofertas = _ordenar(estado.requireData);
        if (ofertas.isEmpty) {
          return const _EstadoMensaje(
            icono: Icons.search_off_rounded,
            titulo: 'Sin ofertas para este producto.',
            detalle: 'Prueba con un nombre más corto o revisa la escritura.',
          );
        }
        final lista = _ListaOfertas(
          consulta: _consulta,
          ofertas: ofertas,
          alActualizar: _buscar,
          cercania: widget.cercania,
          favoritos: widget.favoritos,
        );
        if (!_modoOffline) return lista;
        return Column(
          children: [
            _AvisoOffline(alTocar: _buscar),
            Expanded(child: lista),
          ],
        );
      },
    );
  }
}

class _Sugerencias extends StatelessWidget {
  const _Sugerencias({super.key, required this.onSeleccionar});

  final ValueChanged<String> onSeleccionar;

  static const _populares = [
    'Audífonos',
    'Smartwatch',
    'Monitor 24”',
    'Control inalámbrico',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ColoresApp.lima,
            borderRadius: BorderRadius.circular(26),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: ColoresApp.tinta,
                child: Icon(Icons.lightbulb_rounded, color: ColoresApp.lima),
              ),
              SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Busca con palabras simples',
                      style: TextStyle(
                        color: ColoresApp.tinta,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Por ejemplo: “audífonos” o “control”.',
                      style: TextStyle(color: ColoresApp.tinta, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          'Búsquedas populares',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _populares
              .map(
                (termino) => ActionChip(
                  label: Text(termino),
                  onPressed: () => onSeleccionar(termino),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _AvisoOffline extends StatelessWidget {
  const _AvisoOffline({required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFB65C).withValues(alpha: .22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, color: esquema.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sin conexión · mostrando el último resultado guardado.',
              style: TextStyle(color: esquema.onSurface, fontSize: 12),
            ),
          ),
          TextButton(onPressed: alTocar, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

class _Cargando extends StatefulWidget {
  const _Cargando();

  @override
  State<_Cargando> createState() => _CargandoState();
}

class _CargandoState extends State<_Cargando>
    with SingleTickerProviderStateMixin {
  late final AnimationController _control;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).colorScheme.surface;
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final destello = oscuro ? const Color(0xFF243B4D) : ColoresApp.lima;

    return ListView.builder(
      itemCount: 3,
      itemBuilder: (_, i) => AnimatedBuilder(
        animation: _control,
        builder: (context, child) {
          final brillo = 0.5 + 0.5 * _control.value;
          final caja = Container(
            height: 112,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [
                  baseColor,
                  Color.lerp(baseColor, destello, brillo)!,
                  baseColor,
                ],
                stops: [0.0, 0.5 + 0.25 * (_control.value - 0.5), 1.0],
              ),
            ),
          );
          if (i != 0) return caja;
          return Stack(
            children: [
              caja,
              const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
            ],
          );
        },
      ),
    );
  }
}

class _ListaOfertas extends StatelessWidget {
  const _ListaOfertas({
    required this.consulta,
    required this.ofertas,
    this.alActualizar,
    this.cercania,
    this.favoritos,
  });
  final String consulta;
  final List<Oferta> ofertas;
  final Future<void> Function()? alActualizar;
  final ServicioCercania? cercania;
  final FavoritosController? favoritos;

  @override
  Widget build(BuildContext context) {
    final minimoPrecio =
        ofertas.map((o) => o.precioCentavos).reduce((a, b) => a < b ? a : b);

    final lista = ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: ofertas.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Ofertas para "$consulta"',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2F3ED),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${ofertas.length} tiendas',
                    style: const TextStyle(
                      color: ColoresApp.verdeOscuro,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final indice = i - 1;
        final oferta = ofertas[indice];
        return TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 300 + indice * 90),
          tween: Tween(begin: 0, end: 1),
          curve: Curves.easeOutCubic,
          builder: (_, valor, child) => Opacity(
            opacity: valor,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - valor)),
              child: child,
            ),
          ),
          child: _OfertaCard(
            consulta: consulta,
            oferta: oferta,
            ofertas: ofertas,
            mejor: oferta.precioCentavos == minimoPrecio,
            cercania: cercania,
            favoritos: favoritos,
          ),
        );
      },
    );
    if (alActualizar == null) return lista;
    return RefreshIndicator(
      onRefresh: alActualizar!,
      color: ColoresApp.verdeOscuro,
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: lista,
    );
  }
}

class _InicialOferta extends StatelessWidget {
  const _InicialOferta({required this.inicial, required this.mejor});

  final String inicial;
  final bool mejor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: mejor ? ColoresApp.lima : const Color(0xFFE8EEF3),
        borderRadius: BorderRadius.circular(17),
      ),
      alignment: Alignment.center,
      child: Text(
        inicial.toUpperCase(),
        style: const TextStyle(
          color: ColoresApp.tinta,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _OfertaCard extends StatelessWidget {
  const _OfertaCard({
    required this.consulta,
    required this.oferta,
    required this.ofertas,
    required this.mejor,
    this.cercania,
    this.favoritos,
  });

  final String consulta;
  final Oferta oferta;
  final List<Oferta> ofertas;
  final bool mejor;
  final ServicioCercania? cercania;
  final FavoritosController? favoritos;

  Future<void> _alternarFavorito(BuildContext context) async {
    final ctrl = favoritos;
    if (ctrl == null) return;
    HapticFeedback.selectionClick();
    final resultado = await ctrl.alternar(
      producto: consulta,
      tienda: oferta.tienda,
      precioCentavos: oferta.precioCentavos,
      moneda: oferta.moneda,
    );
    if (!context.mounted) return;
    final texto = switch (resultado) {
      true => 'Guardado en tus favoritos.',
      false => 'Quitado de tus favoritos.',
      null => 'No pudimos actualizar tus favoritos.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final fecha = oferta.actualizadoEn.toLocal();
    String dos(int n) => n.toString().padLeft(2, '0');
    final actualizado =
        '${dos(fecha.day)}/${dos(fecha.month)}/${fecha.year} ${dos(fecha.hour)}:${dos(fecha.minute)}';
    final inicial = oferta.tienda.trim().isEmpty ? '?' : oferta.tienda[0];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () async {
          await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => DetalleOfertaPage(
                oferta: oferta,
                ofertas: ofertas,
                cercania: cercania,
                producto: consulta,
                favoritos: favoritos,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Hero(
                tag: DetalleOfertaPage.etiquetaHero(oferta),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: oferta.img.isNotEmpty
                      ? Image.network(
                          oferta.img,
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _InicialOferta(inicial: inicial, mejor: mejor),
                        )
                      : _InicialOferta(inicial: inicial, mejor: mejor),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            oferta.tienda,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: esquema.onSurface,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (mejor) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ColoresApp.verdeOscuro,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'MEJOR',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Actualizado: $actualizado',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${(oferta.precioCentavos / 100).toStringAsFixed(2)} ${oferta.moneda}',
                    style: TextStyle(
                      color: esquema.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (favoritos != null)
                        ListenableBuilder(
                          listenable: favoritos!,
                          builder: (context, _) {
                            final activo = favoritos!.esFavorito(
                              producto: consulta,
                              tienda: oferta.tienda,
                            );
                            return IconButton(
                              key: Key('oferta-fav-${oferta.tienda}'),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              tooltip: activo
                                  ? 'Quitar de favoritos'
                                  : 'Guardar en favoritos',
                              onPressed: () => _alternarFavorito(context),
                              icon: Icon(
                                activo
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 20,
                                color: activo
                                    ? const Color(0xFFE35168)
                                    : esquema.primary,
                              ),
                            );
                          },
                        ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: esquema.primary,
                        size: 18,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EstadoMensaje extends StatelessWidget {
  const _EstadoMensaje({
    required this.icono,
    required this.titulo,
    required this.detalle,
    this.accion,
    this.alTocar,
  });
  final IconData icono;
  final String titulo;
  final String detalle;
  final String? accion;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: const BoxDecoration(
                color: Color(0xFFE2F3ED),
                shape: BoxShape.circle,
              ),
              child: Icon(icono, color: ColoresApp.verdeOscuro, size: 34),
            ),
            const SizedBox(height: 18),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 7),
            Text(detalle, textAlign: TextAlign.center),
            if (accion != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: alTocar, child: Text(accion!)),
            ],
          ],
        ),
      ),
    );
  }
}
