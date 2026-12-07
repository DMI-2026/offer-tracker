import 'package:cazaofertas/capacidades/servicio_ubicacion.dart';
import 'package:cazaofertas/reportes/reportes_controller.dart';
import 'package:cazaofertas/sesion/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayudas/fakes_firebase.dart';
import '../capacidades/fakes_capacidades.dart';
import '../reportes/fakes_reportes.dart';

/// Prueba de integración del flujo principal con dobles: sesión → nube →
/// capacidad del dispositivo → listado. No depende de Firebase ni de red.
void main() {
  test('iniciar sesión y publicar un reporte con foto y ubicación', () async {
    final authRepo = AuthRepositoryFake();
    addTearDown(authRepo.cerrar);
    final auth = AuthController(authRepo);
    addTearDown(auth.dispose);

    final loginOk = await auth.iniciarSesion(
      correo: 'usuario@example.com',
      contrasena: 'Password1!A',
    );
    expect(loginOk, isTrue);
    final usuario = auth.usuario;
    expect(usuario, isNotNull);

    final repositorio = RepositorioReportesFalso();
    final fotos = AlmacenFotosFalso();
    final reportes = ReportesController(
      repositorio: repositorio,
      fotos: fotos,
      uid: usuario!.id,
    );
    addTearDown(reportes.dispose);

    final guardado = await reportes.crear(
      producto: 'Audífonos',
      tienda: 'Tienda',
      precioCentavos: 49900,
      descripcion: 'Precio visto en tienda',
      zona: 'Centro',
      foto: FotoFalsa.foto,
      posicion: const PosicionAproximada(latitud: 19.7, longitud: -101.2),
    );

    expect(guardado, isTrue);
    expect(authRepo.llamadasInicio, 1);
    expect(reportes.reportes, hasLength(1));
    expect(reportes.reportes.single.uid, usuario.id);
    expect(fotos.guardadas.single, startsWith(usuario.id));
  });
}
