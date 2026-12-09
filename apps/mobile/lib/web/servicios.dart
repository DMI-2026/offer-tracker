// Servicios del dispositivo que usa el diseño de la web (O7, O10, P3, voz).
// Son los mismos servicios probados de la interfaz nativa; esta clase solo los
// reúne para poder sustituirlos por dobles en las pruebas.

import 'package:flutter/widgets.dart';

import '../ajustes/preferencias_ajustes.dart';
import '../ajustes/servicio_permisos.dart';
import '../busqueda/servicio_voz.dart';
import '../capacidades/servicio_compartir.dart';
import '../capacidades/servicio_contacto.dart';
import 'package:url_launcher/url_launcher.dart';

import '../notificaciones/servicio_notificaciones.dart';
import 'datos.dart';

/// Abre un enlace fuera de la app; devuelve false si ninguna app lo abrió.
typedef LanzadorEnlace = Future<bool> Function(Uri url);

class ServiciosWeb {
  ServiciosWeb({
    ServicioCompartir? compartir,
    ServicioContacto? contacto,
    ServicioNotificaciones? notificaciones,
    ServicioPermisos? permisos,
    PreferenciasAjustes? preferencias,
    ServicioVoz? voz,
    LanzadorEnlace? abrirEnlace,
  })  : _compartir = compartir,
        _contacto = contacto,
        _notificaciones = notificaciones,
        _permisos = permisos,
        _preferencias = preferencias,
        _voz = voz,
        _abrirEnlace = abrirEnlace;

  final ServicioCompartir? _compartir;
  final ServicioContacto? _contacto;
  final ServicioNotificaciones? _notificaciones;
  final ServicioPermisos? _permisos;
  final PreferenciasAjustes? _preferencias;
  final ServicioVoz? _voz;
  final LanzadorEnlace? _abrirEnlace;

  // Los del dispositivo se crean al usarlos, no al arrancar.
  late final ServicioCompartir compartir =
      _compartir ?? ServicioCompartirSistema();
  late final ServicioContacto contacto = _contacto ?? ServicioContactoSistema();
  late final ServicioNotificaciones notificaciones =
      _notificaciones ?? ServicioNotificacionesLocal();
  late final ServicioPermisos permisos =
      _permisos ?? ServicioPermisosDispositivo();
  late final PreferenciasAjustes preferencias =
      _preferencias ?? PreferenciasAjustesLocales();
  late final ServicioVoz voz = _voz ?? ServicioVozDispositivo();
  late final LanzadorEnlace abrirEnlace = _abrirEnlace ??
      (url) => launchUrl(url, mode: LaunchMode.externalApplication);
}

/// Entrega los servicios a la ficha, a Ajustes y al buscador. Sin un
/// [ServiciosDeWeb] por encima se usan los del dispositivo.
class ServiciosDeWeb extends InheritedWidget {
  const ServiciosDeWeb({
    super.key,
    required this.servicios,
    required super.child,
  });

  final ServiciosWeb servicios;

  static ServiciosWeb? _predeterminados;

  static ServiciosWeb of(BuildContext context) {
    final d = context.dependOnInheritedWidgetOfExactType<ServiciosDeWeb>();
    return d?.servicios ?? (_predeterminados ??= ServiciosWeb());
  }

  @override
  bool updateShouldNotify(ServiciosDeWeb old) => servicios != old.servicios;
}

/// Enlace público de la app, cuando la oferta no trae uno propio.
const enlaceCazaofertas = 'https://dmi-2026.github.io/offer-tracker/';

/// Texto que la app genera para enviar o compartir una oferta (O7, O10):
/// solo el nombre, el precio publicado y el enlace; nada de la cuenta.
String textoOferta(Producto producto) {
  final enlace =
      producto.enlace.isNotEmpty ? producto.enlace : enlaceCazaofertas;
  return '${producto.nombre} · ${Formato.pesos(producto.mejor.precio)}\n$enlace';
}

/// Texto de propósito del micrófono (docs/permisos.md §2), antes del permiso.
const textoPropositoVoz = 'Usamos el micrófono solo cuando eliges buscar por '
    'voz un producto, y el servicio de voz del teléfono convierte lo que '
    'dices en texto. No guardamos el audio. Si dices que no, puedes escribir '
    'el producto.';
