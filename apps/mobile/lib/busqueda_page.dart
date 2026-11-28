import 'dart:async';

import 'package:flutter/material.dart';

import 'busqueda/repositorio_productos.dart';
import 'busqueda/repositorio_productos_con_cache.dart';
import 'busqueda/servicio_cercania.dart';
import 'busqueda/servicio_conectividad.dart';
import 'busqueda/servicio_voz.dart';
import 'diseno/tema_app.dart';
import 'ficha/detalle_oferta_page.dart';

class BusquedaPage extends StatefulWidget {
  const BusquedaPage({
    super.key,
    required this.repositorio,
    this.conectividad,
    this.servicioVoz,
    this.cercania,
  });
  final RepositorioProductos repositorio;
  final ServicioConectividad? conectividad;
  final ServicioVoz? servicioVoz;
  final ServicioCercania? cercania;

  @override
  State<BusquedaPage> createState() => _BusquedaPageState();
}

class _BusquedaPageState extends State<BusquedaPage> {
  final _texto = TextEditingController();
  Timer? _espera;
  String _consulta = '';
  Future<List<Oferta>>? _resultados;
  bool _modoOffline = false;

  void _editar(String valor) {
    final consulta = valor.trim();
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
    _modoOffline = false;

    final conectividad = widget.conectividad;
    if (conectividad != null && !await conectividad.hayConexion()) {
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
    _texto.text = texto;
    _editar(texto);
  }

  void _limpiar() {
    _espera?.cancel();
    _texto.clear();
    setState(() {
      _consulta = '';
      _resultados = null;
    });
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
              tooltip: 'Filtros',
              onPressed: () {},
              icon: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Compara sin perder tiempo.',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 7),
            const Text(
                'Escribe un producto y ordenamos las ofertas por precio.'),
            const SizedBox(height: 20),
            TextField(
              controller: _texto,
              decoration: InputDecoration(
                hintText: 'Audífonos, celular, monitor…',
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
                    position:
                        Tween(begin: const Offset(0, .025), end: Offset.zero)
                            .animate(animation),
                    child: child,
                  ),
                ),
                child: _contenido(),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _contenido() {
    if (_consulta.isEmpty) {
      return const _Sugerencias(key: ValueKey('sugerencias'));
    }
    return FutureBuilder<List<Oferta>>(
      key: ValueKey(_consulta),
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
                    ofertas: guardadas,
                    alActualizar: _buscar,
                    cercania: widget.cercania,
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
        final ofertas = estado.requireData;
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
  const _Sugerencias({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(children: [
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ColoresApp.lima,
          borderRadius: BorderRadius.circular(26),
        ),
        child: const Row(children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: ColoresApp.tinta,
            child: Icon(Icons.lightbulb_rounded, color: ColoresApp.lima),
          ),
          SizedBox(width: 15),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Busca con palabras simples',
                  style: TextStyle(
                    color: ColoresApp.tinta,
                    fontWeight: FontWeight.w900,
                  )),
              SizedBox(height: 4),
              Text('Por ejemplo: “audífonos” o “control”.',
                  style: TextStyle(color: ColoresApp.tinta, fontSize: 12)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 26),
      Text('Búsquedas populares',
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      const Wrap(spacing: 8, runSpacing: 8, children: [
        Chip(label: Text('Audífonos')),
        Chip(label: Text('Smartwatch')),
        Chip(label: Text('Monitor 24”')),
        Chip(label: Text('Control inalámbrico')),
      ]),
    ]);
  }
}

class _AvisoOffline extends StatelessWidget {
  const _AvisoOffline({required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFB65C).withValues(alpha: .22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(children: [
        const Icon(Icons.cloud_off_rounded, color: ColoresApp.verdeOscuro),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Sin conexión · mostrando el último resultado guardado.',
            style: TextStyle(color: ColoresApp.tinta, fontSize: 12),
          ),
        ),
        TextButton(
          onPressed: alTocar,
          child: const Text('Reintentar'),
        ),
      ]),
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
                  ColoresApp.papel,
                  Color.lerp(ColoresApp.papel, ColoresApp.lima, brillo)!,
                  ColoresApp.papel,
                ],
                stops: [
                  0.0,
                  0.5 + 0.25 * (_control.value - 0.5),
                  1.0,
                ],
              ),
            ),
          );
          if (i != 0) return caja;
          return Stack(
            children: [
              caja,
              const Center(
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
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
  });
  final String consulta;
  final List<Oferta> ofertas;
  final Future<void> Function()? alActualizar;
  final ServicioCercania? cercania;

  @override
  Widget build(BuildContext context) {
    final lista = ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: ofertas.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(children: [
              Expanded(
                child: Text('Ofertas para "$consulta"',
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F3ED),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text('${ofertas.length} tiendas',
                    style: const TextStyle(
                      color: ColoresApp.verdeOscuro,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    )),
              ),
            ]),
          );
        }
        final indice = i - 1;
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
            oferta: ofertas[indice],
            ofertas: ofertas,
            mejor: indice == 0,
            cercania: cercania,
          ),
        );
      },
    );
    if (alActualizar == null) return lista;
    return RefreshIndicator(
      onRefresh: alActualizar!,
      color: ColoresApp.verdeOscuro,
      backgroundColor: ColoresApp.papel,
      child: lista,
    );
  }
}

class _OfertaCard extends StatelessWidget {
  const _OfertaCard({
    required this.oferta,
    required this.ofertas,
    required this.mejor,
    this.cercania,
  });
  final Oferta oferta;
  final List<Oferta> ofertas;
  final bool mejor;
  final ServicioCercania? cercania;

  @override
  Widget build(BuildContext context) {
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
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Hero(
              tag: DetalleOfertaPage.etiquetaHero(oferta),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: mejor ? ColoresApp.lima : const Color(0xFFE8EEF3),
                  borderRadius: BorderRadius.circular(17),
                ),
                alignment: Alignment.center,
                child: Text(inicial.toUpperCase(),
                    style: const TextStyle(
                      color: ColoresApp.tinta,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    )),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(
                        child: Text(oferta.tienda,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: ColoresApp.tinta,
                              fontWeight: FontWeight.w900,
                            )),
                      ),
                      if (mejor) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 4),
                          decoration: BoxDecoration(
                            color: ColoresApp.verdeOscuro,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text('MEJOR',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                              )),
                        ),
                      ],
                    ]),
                    const SizedBox(height: 6),
                    Text('Actualizado: $actualizado',
                        style: const TextStyle(
                            color: ColoresApp.gris, fontSize: 11)),
                  ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(
                  '${(oferta.precioCentavos / 100).toStringAsFixed(2)} ${oferta.moneda}',
                  style: const TextStyle(
                    color: ColoresApp.tinta,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  )),
              const SizedBox(height: 5),
              const Icon(Icons.arrow_forward_rounded,
                  color: ColoresApp.verdeOscuro, size: 18),
            ]),
          ]),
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
        child: Column(mainAxisSize: MainAxisSize.min, children: [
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
          Text(titulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 7),
          Text(detalle, textAlign: TextAlign.center),
          if (accion != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: alTocar, child: Text(accion!)),
          ],
        ]),
      ),
    );
  }
}
