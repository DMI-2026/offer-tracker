// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../diseno/tema_app.dart';
import '../nivelacion_t3/lista_tres_estados_page.dart';
import '../nivelacion_t3/repositorio_ofertas_falso.dart';

class InicioPage extends StatelessWidget {
  const InicioPage({
    super.key,
    required this.irABuscar,
    this.irABuscarTermino,
    this.irAAlertas,
  });

  final VoidCallback irABuscar;
  final ValueChanged<String>? irABuscarTermino;
  final VoidCallback? irAAlertas;

  void _buscarTermino(String termino) {
    if (irABuscarTermino != null) {
      irABuscarTermino!(termino);
    } else {
      irABuscar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              sliver: SliverList.list(
                children: [
                  _Encabezado(onVerAlertas: irAAlertas ?? irABuscar),
                  const SizedBox(height: 24),
                  _HeroAhorro(irABuscar: irABuscar),
                  const SizedBox(height: 28),
                  _TituloSeccion(
                    titulo: 'Explora por categoría',
                    accion: 'Ver todo',
                    alTocarAccion: irABuscar,
                  ),
                  const SizedBox(height: 14),
                  _Categorias(onSeleccionar: _buscarTermino),
                  const SizedBox(height: 30),
                  const _TituloSeccion(
                    titulo: 'Bajaron de precio',
                    accion: 'Esta semana',
                  ),
                  const SizedBox(height: 14),
                  _BajadaCard(alTocar: () => _buscarTermino('audífonos')),
                  const SizedBox(height: 16),
                  _ConsejoCard(alTocar: irAAlertas ?? irABuscar),
                  const SizedBox(height: 16),
                  // IA: Acceso a la pantalla T3 propuesto con ChatGPT.
                  const _NivelacionCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.onVerAlertas});

  final VoidCallback onVerAlertas;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: ColoresApp.tinta,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.local_offer_rounded, color: ColoresApp.lima),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CAZAOFERTAS',
                style: TextStyle(
                  color: esquema.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                'Buenas compras empiezan aquí',
                style: TextStyle(
                  color: esquema.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          key: const Key('inicio-alertas'),
          tooltip: 'Mis alertas',
          onPressed: onVerAlertas,
          icon: const Icon(Icons.notifications_none_rounded),
        ),
      ],
    );
  }
}

class _HeroAhorro extends StatefulWidget {
  const _HeroAhorro({required this.irABuscar});
  final VoidCallback irABuscar;

  @override
  State<_HeroAhorro> createState() => _HeroAhorroState();
}

class _HeroAhorroState extends State<_HeroAhorro> {
  bool visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, .08),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          decoration: BoxDecoration(
            color: ColoresApp.tinta,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: ColoresApp.tinta.withValues(alpha: .18),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -28,
                top: -40,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: ColoresApp.verde.withValues(alpha: .22),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Etiqueta(texto: 'COMPARA ANTES DE COMPRAR'),
                  const SizedBox(height: 18),
                  const Text(
                    'Encuentra el precio\nque sí conviene.',
                    style: TextStyle(
                      color: Colors.white,
                      height: 1.02,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Busca una vez. Nosotros ordenamos las mejores ofertas.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .72),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: widget.irABuscar,
                    style: FilledButton.styleFrom(
                      backgroundColor: ColoresApp.lima,
                      foregroundColor: ColoresApp.tinta,
                    ),
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Buscar un producto'),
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

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ColoresApp.verde.withValues(alpha: .22),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: ColoresApp.lima,
          fontSize: 10,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _TituloSeccion extends StatelessWidget {
  const _TituloSeccion({
    required this.titulo,
    required this.accion,
    this.alTocarAccion,
  });

  final String titulo;
  final String accion;
  final VoidCallback? alTocarAccion;

  @override
  Widget build(BuildContext context) {
    final textoAccion = Text(
      accion,
      style: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w800,
        fontSize: 12,
      ),
    );
    return Row(
      children: [
        Expanded(
          child: Text(titulo, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (alTocarAccion != null)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: alTocarAccion,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: textoAccion,
            ),
          )
        else
          textoAccion,
      ],
    );
  }
}

class _Categorias extends StatelessWidget {
  const _Categorias({required this.onSeleccionar});

  final ValueChanged<String> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    const datos = [
      (Icons.headphones_rounded, 'Audio', 'audífonos', Color(0xFFE8E1FF)),
      (Icons.phone_iphone_rounded, 'Celulares', 'celular', Color(0xFFDDF4EF)),
      (Icons.laptop_mac_rounded, 'Cómputo', 'monitor', Color(0xFFFFE8CE)),
      (Icons.sports_esports_rounded, 'Gaming', 'control', Color(0xFFFFDFE7)),
    ];
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: datos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final (icono, texto, termino, color) = datos[i];
          return Material(
            color: color,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              key: Key('categoria-${texto.toLowerCase()}'),
              borderRadius: BorderRadius.circular(22),
              onTap: () => onSeleccionar(termino),
              child: Container(
                width: 88,
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icono, color: ColoresApp.tinta),
                    Text(
                      texto,
                      style: const TextStyle(
                        color: ColoresApp.tinta,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BajadaCard extends StatelessWidget {
  const _BajadaCard({required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        key: const Key('inicio-bajada-card'),
        borderRadius: BorderRadius.circular(24),
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8E1FF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.headphones_rounded,
                  size: 32,
                  color: ColoresApp.tinta,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Audífonos Bluetooth',
                      style: TextStyle(
                        color: esquema.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mejor precio encontrado',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    r'$450',
                    style: TextStyle(
                      color: esquema.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '−18%',
                    style: TextStyle(
                      color: esquema.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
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

class _ConsejoCard extends StatelessWidget {
  const _ConsejoCard({required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ColoresApp.lima,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        key: const Key('inicio-consejo-alertas'),
        borderRadius: BorderRadius.circular(24),
        onTap: alTocar,
        child: const Padding(
          padding: EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(Icons.auto_graph_rounded, color: ColoresApp.verdeOscuro),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Activa una alerta y te avisamos cuando el precio baje.',
                  style: TextStyle(
                    color: ColoresApp.tinta,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: ColoresApp.tinta),
            ],
          ),
        ),
      ),
    );
  }
}

// IA: Tarjeta propuesta con ChatGPT y adaptada al diseño del proyecto.
class _NivelacionCard extends StatelessWidget {
  const _NivelacionCard();

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const CircleAvatar(
          backgroundColor: ColoresApp.lima,
          child: Icon(Icons.view_list_rounded, color: ColoresApp.verdeOscuro),
        ),
        title: Text(
          'Lista con tres estados',
          style: TextStyle(
            color: esquema.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        subtitle: const Text('Nivelación T3 · José Eduardo · 10.º C'),
        trailing: const Icon(Icons.arrow_forward_rounded),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  ListaTresEstadosPage(repositorio: RepositorioOfertasFalso()),
            ),
          );
        },
      ),
    );
  }
}
