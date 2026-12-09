import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cazaofertas/alertas/repositorio_alertas.dart';
import 'package:cazaofertas/capacidades/almacenamiento_fotos_nube.dart';
import 'package:cazaofertas/capacidades/servicio_foto.dart';
import 'package:cazaofertas/capacidades/servicios_capacidades.dart';
import 'package:cazaofertas/favoritos/repositorio_favoritos.dart';
import 'package:cazaofertas/reportes/reporte.dart';
import 'package:cazaofertas/reportes/repositorio_reportes.dart';
import 'package:cazaofertas/sesion/usuario_sesion.dart';
import 'package:cazaofertas/web/app.dart';
import 'package:cazaofertas/web/sesion.dart';
import 'package:cazaofertas/web/ui.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../capacidades/fakes_capacidades.dart';

const uidPrueba = 'uid-42';

const usuarioVerificado = UsuarioSesion(
  id: uidPrueba,
  correo: 'ana@utez.edu.mx',
  nombre: 'Ana',
  correoVerificado: true,
);

/// JPEG mínimo (firma real) de [bytes] bytes.
Uint8List jpegDePrueba({int bytes = 64}) => Uint8List.fromList([
      0xFF,
      0xD8,
      0xFF,
      0xE0,
      for (var i = 4; i < bytes; i++) i % 251,
    ]);

/// Repositorio real sobre Firestore falso que anota el orden de las bajas.
class RepositorioReportesRegistro implements RepositorioReportes {
  RepositorioReportesRegistro(this._real, this.eventos);

  final RepositorioReportes _real;
  final List<String> eventos;

  /// Mientras no sea null, `listar` espera a que se complete.
  Completer<void>? esperaListar;

  /// Si no es null, `listar` lo lanza (estado de error).
  Object? errorAlListar;

  @override
  Future<List<Reporte>> listar(String uid) async {
    if (esperaListar case final Completer<void> espera) await espera.future;
    if (errorAlListar case final Object error) throw error;
    return _real.listar(uid);
  }

  @override
  Future<void> crear(Reporte reporte) => _real.crear(reporte);

  @override
  Future<void> actualizar(Reporte reporte) => _real.actualizar(reporte);

  @override
  Future<void> borrar(String id) {
    eventos.add('borrar-reporte');
    return _real.borrar(id);
  }
}

/// Fotos de la nube: usa el servicio real (D-17, `fotos/{id}`) pero con bytes
/// fijos en lugar de leer un archivo, para no depender del disco en widgets.
class AlmacenFotosNubePrueba implements ServicioAlmacenamientoFotos {
  AlmacenFotosNubePrueba(FakeFirebaseFirestore db, this.eventos, this.bytes)
      : _nube = AlmacenamientoFotosFirestore(firestore: db);

  final AlmacenamientoFotosFirestore _nube;
  final List<String> eventos;
  Uint8List bytes;
  bool fallarSubida = false;
  bool fallarBorrado = false;
  final List<String> rutasRecibidas = [];

  @override
  Future<void> guardar({
    required String uid,
    required String reporteId,
    required String ruta,
  }) async {
    rutasRecibidas.add(ruta);
    if (fallarSubida) throw Exception('sin red');
    await _nube.subirBytes(uid: uid, reporteId: reporteId, bytes: bytes);
  }

  @override
  Future<void> borrar({required String uid, required String reporteId}) {
    eventos.add('borrar-foto');
    if (fallarBorrado) throw Exception('sin red');
    return _nube.borrar(uid: uid, reporteId: reporteId);
  }

  @override
  Future<bool> existe({required String uid, required String reporteId}) async =>
      false;

  @override
  Future<Uint8List?> leer({required String uid, required String reporteId}) =>
      _nube.leer(uid: uid, reporteId: reporteId);

  @override
  Future<bool> subirCopiaLocal({
    required String uid,
    required String reporteId,
  }) async =>
      false;
}

class EntornoReportes {
  EntornoReportes({
    FotoFalsa? foto,
    UbicacionFalsa? ubicacion,
    BiometriaFalsa? biometria,
    Uint8List? bytesFoto,
  })  : db = FakeFirebaseFirestore(),
        eventos = [],
        foto = foto ?? FotoFalsa(),
        ubicacion = ubicacion ?? UbicacionFalsa(),
        biometria = biometria ?? BiometriaFalsa() {
    repositorio = RepositorioReportesRegistro(
      FirestoreReportesRepository(firestore: db),
      eventos,
    );
    fotos = AlmacenFotosNubePrueba(db, eventos, bytesFoto ?? jpegDePrueba());
  }

  final FakeFirebaseFirestore db;
  final List<String> eventos;
  final FotoFalsa foto;
  final UbicacionFalsa ubicacion;
  final BiometriaFalsa biometria;
  late final RepositorioReportesRegistro repositorio;
  late final AlmacenFotosNubePrueba fotos;

  ServiciosCapacidades get capacidades => ServiciosCapacidades(
        foto: foto,
        almacenFotos: fotos,
        ubicacion: ubicacion,
        biometria: biometria,
      );

  Widget app({UsuarioSesion? usuario = usuarioVerificado}) => CazaApp(
        authRepository: AuthRepositorioMemoria(inicial: usuario),
        repositorioFavoritos: RepositorioFavoritosMemoria(),
        repositorioAlertas: RepositorioAlertasMemoria(),
        repositorioReportes: repositorio,
        capacidades: capacidades,
      );

  /// Un reporte (y su foto si [conFoto]) ya guardados en la nube.
  Future<void> sembrar({
    String id = '${uidPrueba}_0',
    String producto = 'Audífonos Bluetooth',
    String tienda = 'Amazon',
    int centavos = 45000,
    String descripcion = 'En la caja',
    bool conFoto = false,
  }) async {
    await db.collection('reportes').doc(id).set(
          Reporte(
            id: id,
            uid: uidPrueba,
            producto: producto,
            tienda: tienda,
            precioCentavos: centavos,
            descripcion: descripcion,
            zona: 'Centro',
            creado: '2026-12-08T10:00:00.000Z',
            conFoto: conFoto,
          ).aMapa(),
        );
    if (conFoto) {
      await db.collection('fotos').doc(id).set({
        'uid': uidPrueba,
        'datos': base64Encode(fotos.bytes),
        'tipo': 'image/jpeg',
        'creado': '2026-12-08T10:00:00.000Z',
      });
    }
  }
}

Future<void> montarApp(WidgetTester tester, EntornoReportes entorno) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(entorno.app());
  await tester.pumpAndSettle();
}

/// Abre la ficha del primer producto y, desde ella, «Reportar precio».
Future<void> abrirReportar(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(TarjetaProducto).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TarjetaProducto).first, warnIfMissed: false);
  await tester.pumpAndSettle();
  final pildora = find.text('Reportar precio');
  await tester.ensureVisible(pildora);
  await tester.pumpAndSettle();
  await tester.tap(pildora);
  await tester.pumpAndSettle();
}

Future<void> tocarTexto(WidgetTester tester, String texto) async {
  final buscado = find.text(texto);
  await tester.ensureVisible(buscado.last);
  await tester.pumpAndSettle();
  await tester.tap(buscado.last);
  await tester.pumpAndSettle();
}

/// Cuenta → Ajustes → «Mis reportes».
Future<void> irAMisReportes(WidgetTester tester) async {
  await tester.tap(find.text('Cuenta').last);
  await tester.pumpAndSettle();
  final abrir = find.widgetWithText(TextButton, 'Abrir');
  await tester.ensureVisible(abrir);
  await tester.pumpAndSettle();
  await tester.tap(abrir);
  await tester.pumpAndSettle();
}
