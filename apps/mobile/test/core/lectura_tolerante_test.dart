import 'package:cazaofertas/alertas/alerta_guardada.dart';
import 'package:cazaofertas/core/lectura_tolerante.dart';
import 'package:cazaofertas/favoritos/favorito_guardado.dart';
import 'package:cazaofertas/nube/oferta_nube.dart';
import 'package:cazaofertas/reportes/reporte.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> registros;

  setUp(() => registros = <String>[]);

  void registrar(String mensaje) => registros.add(mensaje);

  test('una alerta con tipos incorrectos se ignora y las demás se leen', () {
    final alertas = leerDocumentos<AlertaGuardada>(
      [
        (
          id: 'a1',
          datos: <String, dynamic>{
            'uid': 'u1',
            'termino': 'audífonos',
            'objetivo_centavos': 99900,
            'activa': true,
            'creado': '2026-12-01T10:00:00.000Z',
          },
        ),
        (
          id: 'a2',
          datos: <String, dynamic>{
            'uid': 'u1',
            'termino': 'pantalla',
            'objetivo_centavos': 'mil pesos',
            'activa': 'sí',
            'creado': '2026-12-02T10:00:00.000Z',
          },
        ),
      ],
      AlertaGuardada.desdeMapa,
      coleccion: 'alertas',
      registrar: registrar,
    );

    expect(alertas.map((a) => a.id), ['a1']);
    expect(alertas.single.termino, 'audífonos');
    expect(alertas.single.objetivoCentavos, 99900);
    expect(registros, ['Documento ignorado en alertas: _TypeError']);
  });

  test('un favorito mal formado no rompe la lista', () {
    final favoritos = leerDocumentos<FavoritoGuardado>(
      [
        (id: 'f1', datos: <String, dynamic>{'uid': 'u1', 'producto': 7}),
        (
          id: 'f2',
          datos: <String, dynamic>{
            'uid': 'u1',
            'producto': 'Licuadora',
            'tienda': 'Walmart',
            'precio_centavos': 129900,
            'moneda': 'MXN',
            'creado': '2026-12-03T10:00:00.000Z',
          },
        ),
      ],
      FavoritoGuardado.desdeMapa,
      coleccion: 'favoritos',
      registrar: registrar,
    );

    expect(favoritos.map((f) => f.producto), ['Licuadora']);
    expect(registros, ['Documento ignorado en favoritos: _TypeError']);
  });

  test('un reporte con coordenadas de texto se ignora', () {
    final reportes = leerDocumentos<Reporte>(
      [
        (id: 'r1', datos: <String, dynamic>{'uid': 'u1', 'latitud': '19.4'}),
      ],
      Reporte.desdeMapa,
      coleccion: 'reportes',
      registrar: registrar,
    );

    expect(reportes, isEmpty);
    expect(registros, ['Documento ignorado en reportes: _TypeError']);
  });

  test('una oferta sin datos (documento vacío) se ignora', () {
    final ofertas = leerDocumentos<OfertaNube>(
      [
        (id: 'o1', datos: null),
        (
          id: 'o2',
          datos: <String, dynamic>{
            'producto': 'Café',
            'tienda': 'Soriana',
            'precio_centavos': 15900,
            'moneda': 'MXN',
            'activa': true,
          },
        ),
      ],
      OfertaNube.desdeMapa,
      coleccion: 'ofertas',
      registrar: registrar,
    );

    expect(ofertas.map((o) => o.id), ['o2']);
    expect(registros, ['Documento ignorado en ofertas: _TypeError']);
  });

  test('el registro no incluye el id ni los datos del documento', () {
    leerDocumentos<AlertaGuardada>(
      [
        (
          id: 'id-secreto',
          datos: <String, dynamic>{'uid': 'u1', 'termino': 12345},
        ),
      ],
      AlertaGuardada.desdeMapa,
      coleccion: 'alertas',
      registrar: registrar,
    );

    expect(registros.single, isNot(contains('id-secreto')));
    expect(registros.single, isNot(contains('12345')));
    expect(registros.single, isNot(contains('u1')));
  });

  test('la lista resultante no se puede modificar', () {
    final lista = leerDocumentos<AlertaGuardada>(
      const [],
      AlertaGuardada.desdeMapa,
      coleccion: 'alertas',
      registrar: registrar,
    );

    expect(() => lista.add(AlertaGuardada.desdeMapa('x', const {})),
        throwsUnsupportedError);
  });
}
