// Port de apps/web (index.html + js/app/*.js) a Flutter, 1:1 en diseño y
// comportamiento: misma barra, mismas vistas, mismos textos y mismo estado.

import 'package:flutter/material.dart';

import 'acceso.dart';
import 'datos.dart';
import 'ficha.dart';
import 'identidad.dart';
import 'sesion.dart';
import 'ui.dart';

class CazaApp extends StatefulWidget {
  const CazaApp({super.key});

  @override
  State<CazaApp> createState() => _CazaAppState();
}

class _CazaAppState extends State<CazaApp> {
  late final Future<CazaEstado> _estado = CazaEstado.cargar();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CazaEstado>(
      future: _estado,
      builder: (context, snap) {
        if (!snap.hasData) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: temaCazaofertas(),
            home: const Scaffold(
              body: Center(
                  child: CircularProgressIndicator(
                      color: Caza.tinta, strokeWidth: 2)),
            ),
          );
        }
        // TiendasDe va por encima de MaterialApp para que la ficha y el panel
        // de acceso (rutas nuevas) también vean el estado.
        return TiendasDe(
          estado: snap.data!,
          child: MaterialApp(
            title: 'Cazaofertas',
            debugShowCheckedModeBanner: false,
            theme: temaCazaofertas(),
            home: const _Raiz(),
          ),
        );
      },
    );
  }
}

class _Raiz extends StatefulWidget {
  const _Raiz();

  @override
  State<_Raiz> createState() => _RaizState();
}

class _RaizState extends State<_Raiz> {
  final _buscador = TextEditingController();
  int _vista = 0;

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  void _cambiarVista(int vista) {
    FocusScope.of(context).unfocus();
    setState(() => _vista = vista);
  }

  void _abrirFicha(Producto producto) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: const Color(0x94180E11),
        pageBuilder: (context, animacion, secundaria) =>
            FichaPantalla(producto: producto),
        transitionsBuilder: (context, animacion, secundaria, hijo) {
          final curva = CurvedAnimation(parent: animacion, curve: Caza.raya);
          return SlideTransition(
            position: Tween(begin: const Offset(0, 0.12), end: Offset.zero)
                .animate(curva),
            child: FadeTransition(opacity: curva, child: hijo),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    return Scaffold(
      backgroundColor: Caza.papel,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Topbar(
              controlador: _buscador,
              alCambiar: estado.buscar,
              alIrAGuardados: () => _cambiarVista(1),
              alAbrirCuenta: () => _cambiarVista(3),
            ),
            Expanded(
              child: IndexedStack(
                index: _vista,
                children: [
                  _Inicio(
                      alAbrirFicha: _abrirFicha,
                      alBuscar: (texto) {
                        _buscador.text = texto;
                        estado.buscar(texto);
                      }),
                  _Guardados(alAbrirFicha: _abrirFicha),
                  const _Alertas(),
                  _Cuenta(alAbrirAcceso: () => mostrarAcceso(context)),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _Tabbar(
        vista: _vista,
        alCambiar: _cambiarVista,
        guardados: estado.favoritos.length,
      ),
    );
  }
}

/// .topbar
class _Topbar extends StatelessWidget {
  const _Topbar({
    required this.controlador,
    required this.alCambiar,
    required this.alIrAGuardados,
    required this.alAbrirCuenta,
  });

  final TextEditingController controlador;
  final ValueChanged<String> alCambiar;
  final VoidCallback alIrAGuardados;
  final VoidCallback alAbrirCuenta;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final guardados = estado.favoritos.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: const BoxDecoration(
        color: Caza.tarjeta,
        border: Border(bottom: BorderSide(color: Caza.linea)),
        boxShadow: [
          BoxShadow(
              color: Color(0x0A1C1B18), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(
              color: Color(0x0F1C1B18), blurRadius: 26, offset: Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Caza.tarjeta,
                borderRadius: BorderRadius.circular(Caza.r),
                border: Border.all(color: Caza.linea, width: 1.5),
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 13, right: 6),
                    child:
                        Icon(Icons.search_rounded, size: 17, color: Caza.muted),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controlador,
                      onChanged: alCambiar,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(
                          fontFamily: Caza.ui,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.2),
                      decoration: const InputDecoration(
                        hintText: 'Buscar',
                        contentPadding: EdgeInsets.zero,
                        isCollapsed: true,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controlador,
                    builder: (context, valor, hijo) {
                      if (valor.text.isEmpty) return const SizedBox(width: 7);
                      return IconButton(
                        onPressed: () {
                          controlador.clear();
                          alCambiar('');
                        },
                        visualDensity: VisualDensity.compact,
                        iconSize: 15,
                        color: Caza.muted,
                        icon: const Icon(Icons.close_rounded),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _AccionTop(
            icono: Icons.favorite_border_rounded,
            texto: 'Guardados',
            contador: guardados,
            alTocar: alIrAGuardados,
          ),
          if (estado.sesion != null)
            _AccionTop(
              icono: Icons.logout_rounded,
              texto: 'Salir',
              alTocar: () {
                estado.cerrarSesion();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Sesión cerrada.'),
                    backgroundColor: Caza.tinta,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          _AccionTop(
            icono: Icons.person_outline_rounded,
            texto: estado.sesion?.nombre.isNotEmpty == true
                ? estado.sesion!.nombre
                : (estado.sesion != null ? estado.sesion!.correo : 'Ingresa'),
            alTocar: alAbrirCuenta,
          ),
        ],
      ),
    );
  }
}

class _AccionTop extends StatelessWidget {
  const _AccionTop({
    required this.icono,
    required this.texto,
    required this.alTocar,
    this.contador = 0,
  });

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;
  final int contador;

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final conTexto = ancho >= 420;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(Caza.rSm),
      child: InkWell(
        onTap: alTocar,
        borderRadius: BorderRadius.circular(Caza.rSm),
        child: SizedBox(
          height: 46,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: conTexto ? 10 : 8),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icono, size: 20, color: Caza.tinta),
                    if (contador > 0)
                      Positioned(
                        top: -6,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Caza.amarillo,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$contador',
                            style: const TextStyle(
                              fontFamily: Caza.ui,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Caza.tinta,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (conTexto) ...[
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 82),
                    child: Text(
                      texto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: Caza.ui,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                        color: Caza.tinta,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// .tabbar
class _Tabbar extends StatelessWidget {
  const _Tabbar(
      {required this.vista, required this.alCambiar, required this.guardados});

  final int vista;
  final ValueChanged<int> alCambiar;
  final int guardados;

  static const _tabs = [
    ('search', 'Buscar'),
    ('heart', 'Guardados'),
    ('bell', 'Alertas'),
    ('user', 'Cuenta'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF5FBFAF6),
        border: Border(top: BorderSide(color: Caza.linea)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => alCambiar(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              iconoDe(_tabs[i].$1),
                              size: 21,
                              color: vista == i ? Caza.tinta : Caza.muted,
                            ),
                            if (i == 1 && guardados > 0)
                              Positioned(
                                top: -5,
                                right: -9,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Caza.amarillo,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$guardados',
                                    style: const TextStyle(
                                      fontFamily: Caza.ui,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: Caza.tinta,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _tabs[i].$2,
                          style: TextStyle(
                            fontFamily: Caza.ui,
                            fontSize: 10,
                            fontWeight:
                                vista == i ? FontWeight.w700 : FontWeight.w500,
                            color: vista == i ? Caza.tinta : Caza.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// #vista-inicio
class _Inicio extends StatelessWidget {
  const _Inicio({required this.alAbrirFicha, required this.alBuscar});

  final ValueChanged<Producto> alAbrirFicha;
  final ValueChanged<String> alBuscar;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final base = estado.listaBase;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SeccionCab(
                  titulo: 'Cazaofertas', estilo: Caza.titulo, dato: ''),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Compara precios entre tiendas y guarda lo que te interesa.',
                        style: Caza.heroSub,
                      ),
                    ),
                  ],
                ),
              ),
              SeccionCab(
                titulo: 'OFERTAS',
                dato: base.length == 1
                    ? '1 producto'
                    : '${base.length} productos',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                        fontFamily: Caza.ui,
                        fontSize: 10.5,
                        height: 1.5,
                        color: Caza.muted),
                    children: [
                      TextSpan(text: 'Ofertas de la comunidad de '),
                      TextSpan(
                        text: 'Promodescuentos',
                        style: TextStyle(
                            color: Caza.tinta,
                            decoration: TextDecoration.underline),
                      ),
                      TextSpan(
                        text:
                            '. Cada oferta abre su publicación original; los precios pueden cambiar.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        if (base.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Vacio(
              icono: 'search',
              texto: 'No encontramos productos con “${estado.consulta}”.',
              accion: CazaBoton(
                texto: 'Limpiar filtros',
                tipo: TipoBoton.fantasma,
                sm: true,
                alTocar: () => alBuscar(''),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.66,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, indice) {
                  final producto = base[indice % base.length];
                  return TarjetaProducto(
                    key: ValueKey('tarjeta-${producto.id}-$indice'),
                    producto: producto,
                    guardado: estado.esFavorito(producto.id),
                    alAbrir: () => alAbrirFicha(producto),
                    alGuardar: () => estado.alternarFavorito(producto),
                  );
                },
                childCount: base.length,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

/// #vista-favoritos
class _Guardados extends StatelessWidget {
  const _Guardados({required this.alAbrirFicha});

  final ValueChanged<Producto> alAbrirFicha;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final productos = estado.productosGuardados;
    return ListView(
      children: [
        SeccionCab(titulo: 'FAVORITOS', dato: '${productos.length} guardados'),
        if (productos.isEmpty)
          const Vacio(icono: 'heart', texto: 'Aún no guardas productos.')
        else
          for (final producto in productos)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: FilaLista(
                hijo: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Caza.rSm),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: ImagenProducto(src: producto.img),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            producto.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Caza.filaTitulo,
                          ),
                          Text(producto.marca, style: Caza.filaSub),
                          Text(
                            Formato.pesos(producto.precioMin),
                            style: const TextStyle(
                              fontFamily: Caza.ui,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: Caza.tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconoMini(
                      icono: 'flecha',
                      etiqueta: 'Ver ficha',
                      alTocar: () => alAbrirFicha(producto),
                    ),
                    IconoMini(
                      icono: 'x',
                      etiqueta: 'Quitar de favoritos',
                      alTocar: () => estado.quitarFavorito(producto.id),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// #vista-alertas
class _Alertas extends StatelessWidget {
  const _Alertas();

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final alertas = estado.alertas;
    return ListView(
      children: [
        SeccionCab(titulo: 'ALERTAS', dato: '${alertas.length} alertas'),
        if (alertas.isEmpty)
          const Vacio(
              icono: 'bell',
              texto: 'Crea una alerta desde la ficha de un producto.')
        else
          for (final alerta in alertas)
            if (estado.porId(alerta.productoId) != null)
              Builder(builder: (context) {
                final producto = estado.porId(alerta.productoId)!;
                final alcanzado = producto.precioMin <= alerta.objetivo;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: FilaLista(
                    hijo: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(Caza.rSm),
                          child: SizedBox(
                            width: 54,
                            height: 54,
                            child: ImagenProducto(src: producto.img),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                producto.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Caza.filaTitulo,
                              ),
                              Text(
                                'Precio objetivo ${Formato.pesos(alerta.objetivo)}',
                                style: Caza.filaSub,
                              ),
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Etiqueta(
                                  texto: alcanzado
                                      ? 'Precio alcanzado'
                                      : (alerta.activa ? 'Activa' : 'Pausada'),
                                  alcanzado: alcanzado,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Interruptor(
                          activo: alerta.activa,
                          alTocar: () => estado.alternarAlerta(alerta.id),
                        ),
                        IconoMini(
                          icono: 'x',
                          etiqueta: 'Borrar alerta',
                          alTocar: () => estado.borrarAlerta(alerta.id),
                        ),
                      ],
                    ),
                  ),
                );
              }),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// #vista-perfil
class _Cuenta extends StatelessWidget {
  const _Cuenta({required this.alAbrirAcceso});

  final VoidCallback alAbrirAcceso;

  @override
  Widget build(BuildContext context) {
    final estado = TiendasDe.of(context);
    final sesion = estado.sesion;
    return ListView(
      children: [
        const SeccionCab(titulo: 'CUENTA'),
        if (sesion == null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Caza.linea),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Inicia sesión',
                  style: TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: Caza.tinta,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Tu cuenta es real y la gestiona Firebase. Tus guardados y alertas se quedan en este dispositivo.',
                  style: TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 12,
                      height: 1.5,
                      color: Caza.muted),
                ),
                const SizedBox(height: 14),
                CazaBoton(
                    texto: 'Entrar', bloque: true, alTocar: alAbrirAcceso),
              ],
            ),
          )
        else ...[
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Caza.tinta,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                      color: Color(0xFF2B2A26), shape: BoxShape.circle),
                  child: const Icon(Icons.person_outline_rounded,
                      color: Caza.amarillo, size: 24),
                ),
                const SizedBox(height: 10),
                Text(
                  sesion.nombre.isNotEmpty ? sesion.nombre : sesion.correo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: Caza.ui,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sesion.correo,
                  style: const TextStyle(
                      fontFamily: Caza.ui,
                      fontSize: 11.5,
                      color: Color(0x8CFFFFFF)),
                ),
                const SizedBox(height: 10),
                Etiqueta(
                  texto: sesion.verificado
                      ? 'Correo verificado'
                      : 'Correo sin verificar',
                  alcanzado: sesion.verificado,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _CajaStat(
                    valor: '${estado.favoritos.length}', etiqueta: 'GUARDADOS'),
                const SizedBox(width: 8),
                _CajaStat(
                    valor: '${estado.alertas.length}', etiqueta: 'ALERTAS'),
                const SizedBox(width: 8),
                _CajaStat(
                    valor: '${estado.catalogo.length}', etiqueta: 'PRODUCTOS'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!sesion.verificado)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: CazaBoton(
                texto: 'Reenviar correo de verificación',
                tipo: TipoBoton.fantasma,
                bloque: true,
                alTocar: () async {
                  try {
                    await Auth.reenviarVerificacion(sesion.idToken);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Te enviamos otro correo de verificación.'),
                          backgroundColor: Caza.tinta,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('$e'), backgroundColor: Caza.tinta),
                      );
                    }
                  }
                },
              ),
            ),
          const SizedBox(height: 14),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Caza.linea)),
            ),
            child: Column(
              children: [
                const _Opcion(
                  icono: 'privacidad',
                  titulo: 'Privacidad',
                  detalle:
                      'La cuenta la gestiona Firebase Auth. Guardados y alertas viven solo en este dispositivo.',
                ),
                _Opcion(
                  icono: 'salir',
                  titulo: 'Cerrar sesión',
                  detalle: 'Vuelve a la vista pública.',
                  flecha: true,
                  alTocar: estado.cerrarSesion,
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 18, 14, 24),
            child: Text(
              'Cazaofertas v1.0 · móvil',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: Caza.ui, fontSize: 10.5, color: Caza.muted),
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _CajaStat extends StatelessWidget {
  const _CajaStat({required this.valor, required this.etiqueta});

  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          border: Border.all(color: Caza.linea),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              valor,
              style: const TextStyle(
                fontFamily: Caza.ui,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: Caza.tinta,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              etiqueta,
              style: const TextStyle(
                fontFamily: Caza.ui,
                fontSize: 9,
                letterSpacing: 0.8,
                color: Caza.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.titulo,
    required this.detalle,
    this.alTocar,
    this.flecha = false,
  });

  final String icono;
  final String titulo;
  final String detalle;
  final VoidCallback? alTocar;
  final bool flecha;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Caza.linea))),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: Caza.arena, borderRadius: BorderRadius.circular(10)),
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
                        color: Caza.muted),
                  ),
                ],
              ),
            ),
            if (flecha)
              const Icon(Icons.arrow_forward_rounded,
                  size: 15, color: Caza.muted),
          ],
        ),
      ),
    );
  }
}
