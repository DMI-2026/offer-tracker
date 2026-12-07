import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ajustes/ajustes_page.dart';
import '../core/formato.dart';
import '../core/validacion.dart';
import '../diseno/tema_app.dart';
import '../notificaciones/servicio_avisos_push.dart';
import '../notificaciones/servicio_notificaciones.dart';
import '../sesion/usuario_sesion.dart';
import 'oferta_nube.dart';
import 'ofertas_nube_controller.dart';
import 'repositorio_ofertas_nube.dart';

class CuentaNubePage extends StatefulWidget {
  const CuentaNubePage({
    super.key,
    required this.usuario,
    required this.repositorio,
    required this.onCerrarSesion,
    this.brillo,
    this.onCambiarTema,
    this.notificaciones,
    this.avisos,
  });

  final UsuarioSesion usuario;
  final RepositorioOfertasNube repositorio;
  final Future<void> Function() onCerrarSesion;
  final Brightness? brillo;
  final Future<void> Function(Brightness)? onCambiarTema;
  final ServicioNotificaciones? notificaciones;
  final ServicioAvisosPush? avisos;

  @override
  State<CuentaNubePage> createState() => _CuentaNubePageState();
}

class _CuentaNubePageState extends State<CuentaNubePage> {
  late final OfertasNubeController _controller;
  final _producto = TextEditingController();
  final _tienda = TextEditingController();
  final _precio = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = OfertasNubeController(widget.repositorio)
      ..iniciar(widget.usuario.id);
  }

  @override
  void dispose() {
    _controller.dispose();
    _producto.dispose();
    _tienda.dispose();
    _precio.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final precio = Validadores.precioDesdeTexto(_precio.text);
    final error = Validadores.producto(_producto.text) ??
        Validadores.tienda(_tienda.text) ??
        (precio == null ? Validadores.mensajePrecioTexto : null);
    if (error != null || precio == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Completa los campos.')),
      );
      return;
    }
    final guardada = await _controller.crear(
      producto: _producto.text,
      tienda: _tienda.text,
      precioCentavos: precio,
    );
    if (guardada && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Oferta agregada al catálogo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuenta y nube'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: widget.onCerrarSesion,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          // Mientras carga se muestra el indicador en lugar de la lista.
          // El catálogo solo se muestra a editores (#108).
          final visibles = !_controller.esEditor || _controller.cargando
              ? const <OfertaNube>[]
              : _controller.ofertas;
          // Lista perezosa: solo se construyen las tarjetas visibles.
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                sliver: SliverList.list(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: ColoresApp.tinta,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 29,
                            backgroundColor: ColoresApp.lima,
                            child: Icon(Icons.person_rounded,
                                color: ColoresApp.tinta),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.usuario.nombre.isEmpty
                                      ? 'Cuenta de Cazaofertas'
                                      : widget.usuario.nombre,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.usuario.correo,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // #108: solo las cuentas de `editores/{uid}` pueden
                    // escribir el catálogo; a las demás no se les muestra un
                    // formulario que siempre falla ni una lista que no
                    // pueden cambiar (para buscar precios está Buscar).
                    if (_controller.esEditor) ...[
                      const SizedBox(height: 22),
                      Text(
                        'Catálogo de ofertas',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Tu cuenta es editora: las ofertas que agregues aquí las '
                        'ven todas las cuentas.',
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('nube-producto'),
                        controller: _producto,
                        maxLength: LimitesApp.productoMax,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(
                              LimitesApp.productoMax),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Producto',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('nube-tienda'),
                        controller: _tienda,
                        maxLength: LimitesApp.tiendaMax,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(
                              LimitesApp.tiendaMax),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Tienda',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('nube-precio'),
                        controller: _precio,
                        keyboardType: EntradaPrecio.teclado,
                        inputFormatters: EntradaPrecio.formateadores,
                        decoration: const InputDecoration(
                          labelText: EntradaPrecio.etiqueta,
                          hintText: EntradaPrecio.ejemplo,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        key: const Key('nube-guardar'),
                        onPressed: _controller.cargando ? null : _guardar,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Agregar al catálogo'),
                      ),
                      if (_controller.error.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          _controller.error,
                          key: const Key('error-nube'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Ofertas del catálogo',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Recargar',
                            onPressed: _controller.cargar,
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                      if (_controller.cargando)
                        const Center(child: CircularProgressIndicator())
                      else if (_controller.error.isNotEmpty &&
                          _controller.ofertas.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _controller.error,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  key: const Key('nube-reintentar'),
                                  onPressed: _controller.cargar,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Reintentar'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (_controller.ofertas.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(18),
                            child:
                                Text('Todavía no hay ofertas en el catálogo.'),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: visibles.length,
                  itemBuilder: (context, indice) {
                    final oferta = visibles[indice];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.local_offer_outlined),
                        title: Text(oferta.producto),
                        subtitle: Text(oferta.tienda),
                        trailing: Text(
                          '${(oferta.precioCentavos / 100).toStringAsFixed(2)} ${oferta.moneda}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: SliverList.list(
                  children: [
                    const SizedBox(height: 20),
                    if (widget.onCambiarTema != null)
                      SwitchListTile(
                        key: const Key('cambiar-tema'),
                        value: widget.brillo == Brightness.dark,
                        onChanged: (activo) => widget.onCambiarTema!(
                          activo ? Brightness.dark : Brightness.light,
                        ),
                        secondary: const Icon(Icons.dark_mode_outlined),
                        title: const Text('Modo oscuro'),
                        subtitle:
                            const Text('Se guarda para la próxima apertura.'),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AjustesPage(
                            notificaciones: widget.notificaciones,
                            avisos: widget.avisos,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Abrir ajustes y notificaciones'),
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
