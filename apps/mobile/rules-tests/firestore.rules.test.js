import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  setDoc,
  updateDoc,
} from 'firebase/firestore';
import { createRequire } from 'node:module';

// El mapeo real de la API (#67): si diverge de las reglas, falla aquí.
const { aDocumentoFirestore } = createRequire(import.meta.url)(
  '../../api/src/db/alertasRepositorio.js',
);

const projectId = 'offer-tracker-10c-rules-test';
let ambiente;

before(async () => {
  ambiente = await initializeTestEnvironment({ projectId });
});

beforeEach(async () => {
  await ambiente.clearFirestore();
});

after(async () => {
  await ambiente.cleanup();
});

// #39: crear o editar reportes exige correo verificado (claim email_verified).
function cuentaVerificada(uid) {
  return ambiente.authenticatedContext(uid, { email_verified: true });
}

function ofertaValida() {
  return {
    producto: 'Audífonos Bluetooth',
    tienda: 'Tienda de prueba',
    precio_centavos: 49900,
    moneda: 'MXN',
    activa: true,
  };
}

test('una cuenta normal lee ofertas pero no puede escribirlas', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'ofertas/oferta-1'), ofertaValida()),
  );

  const db = ambiente.authenticatedContext('usuario-normal').firestore();
  await assertSucceeds(getDoc(doc(db, 'ofertas/oferta-1')));
  await assertFails(setDoc(doc(db, 'ofertas/oferta-2'), ofertaValida()));
});

test('una cuenta de editores crea ofertas válidas', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'editores/editor-1'), { activo: true }),
  );

  const db = ambiente.authenticatedContext('editor-1').firestore();
  await assertSucceeds(setDoc(doc(db, 'ofertas/oferta-1'), ofertaValida()));
});

test('nadie puede borrar ofertas, ni siquiera un editor', async () => {
  await ambiente.withSecurityRulesDisabled(async (contexto) => {
    const db = contexto.firestore();
    await setDoc(doc(db, 'editores/editor-1'), { activo: true });
    await setDoc(doc(db, 'ofertas/oferta-1'), ofertaValida());
  });

  const db = ambiente.authenticatedContext('editor-1').firestore();
  await assertFails(deleteDoc(doc(db, 'ofertas/oferta-1')));
});

test('el perfil propio admite solo correo y nombre', async () => {
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  const perfil = doc(db, 'usuarios/usuario-1');

  await assertSucceeds(
    setDoc(perfil, { correo: 'jose@utez.edu.mx', nombre: 'José Eduardo' }),
  );
  await assertFails(
    setDoc(perfil, {
      correo: 'jose@utez.edu.mx',
      nombre: 'José Eduardo',
      rol: 'admin',
    }),
  );
  assert.equal((await getDoc(perfil)).data().nombre, 'José Eduardo');
});

function reporteValido(uid) {
  return {
    uid,
    producto: 'Audífonos',
    tienda: 'Tienda',
    precio_centavos: 49900,
    descripcion: 'Precio real',
    zona: 'Centro',
    latitud: 19.7,
    longitud: -101.2,
    creado: '2026-11-27T10:00:00.000Z',
  };
}

test('el dueño crea, consulta, edita y borra su reporte', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  const referencia = doc(db, 'reportes/usuario-1_0');

  await assertSucceeds(setDoc(referencia, reporteValido('usuario-1')));
  await assertSucceeds(getDoc(referencia));
  await assertSucceeds(
    setDoc(referencia, { ...reporteValido('usuario-1'), zona: 'Norte' }),
  );
  await assertSucceeds(deleteDoc(referencia));
});

function alertaValida(uid) {
  return {
    uid,
    termino: 'Audífonos',
    objetivo_centavos: 42000,
    activa: true,
    creado: '2026-11-28T10:00:00.000Z',
  };
}

test('el dueño gestiona sus alertas y otra cuenta no puede verlas', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  const referencia = doc(db, 'alertas/usuario-1_0');

  await assertSucceeds(setDoc(referencia, alertaValida('usuario-1')));
  await assertSucceeds(getDoc(referencia));
  await assertSucceeds(
    setDoc(referencia, { ...alertaValida('usuario-1'), activa: false }),
  );

  const ajeno = cuentaVerificada('usuario-2').firestore();
  const ajena = doc(ajeno, 'alertas/usuario-1_0');
  await assertFails(getDoc(ajena));
  await assertFails(setDoc(ajena, alertaValida('usuario-2')));
  await assertFails(deleteDoc(ajena));
  await assertSucceeds(deleteDoc(referencia));
});

test('otra cuenta no puede leer, editar ni borrar el reporte', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(
      doc(contexto.firestore(), 'reportes/usuario-1_1'),
      reporteValido('usuario-1'),
    ),
  );

  const ajeno = cuentaVerificada('usuario-2').firestore();
  const referencia = doc(ajeno, 'reportes/usuario-1_1');

  await assertFails(getDoc(referencia));
  await assertFails(setDoc(referencia, reporteValido('usuario-2')));
  await assertFails(deleteDoc(referencia));
});

test('cada usuario administra únicamente sus propios favoritos', async () => {
  const dbPropia = ambiente.authenticatedContext('usuario-1').firestore();
  const fav = doc(dbPropia, 'favoritos/fav-1');
  const datos = {
    uid: 'usuario-1',
    producto: 'Audífonos Bluetooth',
    tienda: 'Mercado Libre',
    precio_centavos: 45000,
    moneda: 'MXN',
    creado: '2026-11-28T10:00:00.000Z',
  };

  await assertSucceeds(setDoc(fav, datos));
  await assertSucceeds(getDoc(fav));

  const dbAjena = ambiente.authenticatedContext('usuario-2').firestore();
  const favAjeno = doc(dbAjena, 'favoritos/fav-1');
  await assertFails(getDoc(favAjeno));
  await assertFails(deleteDoc(favAjeno));

  await assertSucceeds(deleteDoc(fav));
});

test('un editor desactivado no puede crear ofertas', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'editores/editor-off'), { activo: false }),
  );
  const db = ambiente.authenticatedContext('editor-off').firestore();
  await assertFails(setDoc(doc(db, 'ofertas/oferta-off'), ofertaValida()));
});

test('rechaza ofertas con tipos inválidos o precio negativo', async () => {
  const db = ambiente.authenticatedContext('editor-1').firestore();
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'editores/editor-1'), { activo: true }),
  );
  const base = doc(db, 'ofertas/oferta-invalida');
  await assertFails(setDoc(base, { ...ofertaValida(), precio_centavos: -1 }));
  await assertFails(setDoc(base, { ...ofertaValida(), producto: 123 }));
  await assertFails(setDoc(base, { ...ofertaValida(), activa: 'sí' }));
});

test('no se puede crear un reporte con uid ajeno', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-2_0'), reporteValido('usuario-2')),
  );
});

test('#39: sin correo verificado no se crean ni editan reportes', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(
      doc(contexto.firestore(), 'reportes/usuario-1_2'),
      reporteValido('usuario-1'),
    ),
  );

  // Claim explícito en false y claim ausente: ambos se rechazan.
  for (const claims of [{ email_verified: false }, {}]) {
    const db = ambiente.authenticatedContext('usuario-1', claims).firestore();
    await assertFails(
      setDoc(doc(db, 'reportes/usuario-1_3'), reporteValido('usuario-1')),
    );
    await assertFails(
      setDoc(doc(db, 'reportes/usuario-1_2'), {
        ...reporteValido('usuario-1'),
        zona: 'Norte',
      }),
    );
    // Sus datos previos los sigue pudiendo consultar.
    await assertSucceeds(getDoc(doc(db, 'reportes/usuario-1_2')));
  }
});

test('#39: sin correo verificado sí puede borrar su reporte', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(
      doc(contexto.firestore(), 'reportes/usuario-1_2'),
      reporteValido('usuario-1'),
    ),
  );
  const db = ambiente
    .authenticatedContext('usuario-1', { email_verified: false })
    .firestore();
  await assertSucceeds(deleteDoc(doc(db, 'reportes/usuario-1_2')));
});

// C-18 (reemplaza a C-14): las reglas aplican los mismos límites que la app y
// la API. Antes estas tres pruebas documentaban que se aceptaba cualquier cosa.
test('C-18: textos fuera de límite se rechazan; en el límite se aceptan', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-1_10'), {
      ...reporteValido('usuario-1'),
      producto: 'x'.repeat(5000),
      descripcion: 'y'.repeat(5000),
    }),
  );
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-1_11'), { ...reporteValido('usuario-1'), producto: 'x' }),
  );
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-1_12'), { ...reporteValido('usuario-1'), zona: '' }),
  );
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_13'), {
      ...reporteValido('usuario-1'),
      producto: 'x'.repeat(120),
      tienda: 't'.repeat(80),
      descripcion: 'd'.repeat(500),
      zona: 'z'.repeat(80),
    }),
  );
  await assertFails(
    setDoc(doc(db, 'alertas/usuario-1_1'), { ...alertaValida('usuario-1'), termino: 'x'.repeat(121) }),
  );
  await assertFails(
    setDoc(doc(db, 'favoritos/largo'), { ...favoritoValido('usuario-1'), tienda: 't'.repeat(81) }),
  );
  await assertFails(
    setDoc(doc(db, 'favoritos/moneda'), { ...favoritoValido('usuario-1'), moneda: 'PESOS' }),
  );
  await assertFails(
    setDoc(doc(db, 'usuarios/usuario-1'), { correo: 'a@b.mx', nombre: 'n'.repeat(61) }),
  );
});

test('C-18: precios por encima del máximo se rechazan', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-1_14'), {
      ...reporteValido('usuario-1'),
      precio_centavos: 10000000001,
    }),
  );
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_15'), {
      ...reporteValido('usuario-1'),
      precio_centavos: 10000000000,
    }),
  );
  await assertFails(
    setDoc(doc(db, 'alertas/usuario-1_2'), {
      ...alertaValida('usuario-1'),
      objetivo_centavos: 10000000001,
    }),
  );
});

test('C-18: latitud y longitud fuera de rango se rechazan', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-1_16'), {
      ...reporteValido('usuario-1'),
      latitud: 999.5,
      longitud: -999.5,
    }),
  );
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_17'), {
      ...reporteValido('usuario-1'),
      latitud: -90.0,
      longitud: 179.999,
    }),
  );
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_18'), {
      ...reporteValido('usuario-1'),
      latitud: null,
      longitud: null,
    }),
  );
});

test('C-18: creado es una fecha ISO como la de Dart o JS', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-1_19'), { ...reporteValido('usuario-1'), creado: 'no-es-fecha' }),
  );
  // toIso8601String() de Dart, sin zona y con microsegundos.
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_20'), {
      ...reporteValido('usuario-1'),
      creado: '2026-12-05T10:00:00.123456',
    }),
  );
  // toISOString() de JS (la API).
  await assertSucceeds(
    setDoc(doc(db, 'alertas/usuario-1_3'), {
      ...alertaValida('usuario-1'),
      creado: '2026-12-05T10:00:00.000Z',
    }),
  );
});

test('D-13: un reporte con foto_url se rechaza, aunque esté vacía', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertSucceeds(setDoc(doc(db, 'reportes/usuario-1_21'), reporteValido('usuario-1')));
  for (const foto of [
    '',
    'fotos/usuario-1/r2.jpg',
    'https://firebasestorage.googleapis.com/v0/b/x/o/f.jpg?token=abc',
  ]) {
    await assertFails(
      setDoc(doc(db, 'reportes/usuario-1_22'), { ...reporteValido('usuario-1'), foto_url: foto }),
    );
  }
  await assertFails(
    updateDoc(doc(db, 'reportes/usuario-1_21'), { foto_url: 'fotos/usuario-1/r1.jpg' }),
  );
});

test('D-13: un reporte viejo con foto_url se lee y se edita quitando ese campo', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'reportes/usuario-1_23'), {
      ...reporteValido('usuario-1'),
      foto_url: '',
    }),
  );
  const db = cuentaVerificada('usuario-1').firestore();
  const referencia = doc(db, 'reportes/usuario-1_23');
  await assertSucceeds(getDoc(referencia));
  // Conservar el campo ya no pasa `keys().hasOnly`.
  await assertFails(updateDoc(referencia, { zona: 'Norte' }));
  // Así edita la app (repositorio_reportes.dart): borra `foto_url`.
  await assertSucceeds(
    updateDoc(referencia, { zona: 'Norte', foto_url: deleteField() }),
  );
  assert.equal((await getDoc(referencia)).data().foto_url, undefined);
});

test('precio 0 se rechaza en reportes pero se acepta en favoritos', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(
    setDoc(
      doc(db, 'reportes/usuario-1_24'),
      { ...reporteValido('usuario-1'), precio_centavos: 0 },
    ),
  );
  await assertSucceeds(
    setDoc(doc(db, 'favoritos/fav-cero'), {
      uid: 'usuario-1',
      producto: 'Audífonos',
      tienda: 'Tienda',
      precio_centavos: 0,
      moneda: 'MXN',
      creado: '2026-11-28T10:00:00.000Z',
    }),
  );
});

// #49: casos de rechazo que faltaban.
function favoritoValido(uid) {
  return {
    uid,
    producto: 'Audífonos',
    tienda: 'Tienda',
    precio_centavos: 49900,
    moneda: 'MXN',
    creado: '2026-11-28T10:00:00.000Z',
  };
}

test('#49: el dueño no puede cambiar el uid de su reporte', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  const referencia = doc(db, 'reportes/usuario-1_25');
  await assertSucceeds(setDoc(referencia, reporteValido('usuario-1')));

  await assertFails(setDoc(referencia, reporteValido('usuario-2')));
  assert.equal((await getDoc(referencia)).data().uid, 'usuario-1');
});

test('#49: no se crean alertas ni favoritos con uid ajeno', async () => {
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  const verificada = cuentaVerificada('usuario-1').firestore();
  await assertFails(setDoc(doc(verificada, 'alertas/usuario-1_4'), alertaValida('usuario-2')));
  await assertFails(
    setDoc(doc(db, 'favoritos/ajeno'), favoritoValido('usuario-2')),
  );
});

test('#49: el dueño no puede cambiar el uid de su alerta ni de su favorito', async () => {
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  const alerta = doc(cuentaVerificada('usuario-1').firestore(), 'alertas/usuario-1_5');
  const favorito = doc(db, 'favoritos/favorito-uid');
  await assertSucceeds(setDoc(alerta, alertaValida('usuario-1')));
  await assertSucceeds(setDoc(favorito, favoritoValido('usuario-1')));

  await assertFails(setDoc(alerta, alertaValida('usuario-2')));
  await assertFails(setDoc(favorito, favoritoValido('usuario-2')));
});

test('#67: una alerta creada por la API se puede pausar y borrar desde la app', async () => {
  const alertaApi = {
    id: 'alerta-api',
    usuarioId: 'usuario-1',
    productoId: 'Audífonos',
    montoObjetivoCentavos: 45000,
    moneda: 'MXN',
    estado: 'activa',
    creadoEn: '2026-12-05T10:00:00.000Z',
  };
  // firebase-admin ignora las reglas: se siembra como lo haría la API.
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'alertas/alerta-api'), aDocumentoFirestore(alertaApi)),
  );
  // La API ya exige correo verificado para crearla.
  const db = cuentaVerificada('usuario-1').firestore();
  const referencia = doc(db, 'alertas/alerta-api');
  await assertSucceeds(getDoc(referencia));
  await assertSucceeds(updateDoc(referencia, { activa: false }));
  await assertSucceeds(deleteDoc(referencia));
});

test('#67: con campos extra (formato anterior de la API) la app ya no puede editarla', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'alertas/alerta-extra'), {
      ...alertaValida('usuario-1'),
      usuarioId: 'usuario-1',
      moneda: 'MXN',
      estado: 'activa',
    }),
  );
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(updateDoc(doc(db, 'alertas/alerta-extra'), { activa: false }));
});

test('alertas: sin correo verificado no se crean ni editan, pero sí se borran', async () => {
  for (const claims of [{ email_verified: false }, {}]) {
    const db = ambiente.authenticatedContext('usuario-1', claims).firestore();
    await assertFails(setDoc(doc(db, 'alertas/usuario-1_0'), alertaValida('usuario-1')));
  }
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'alertas/usuario-1_7'), alertaValida('usuario-1')),
  );
  const sinVerificar = ambiente
    .authenticatedContext('usuario-1', { email_verified: false })
    .firestore();
  const referencia = doc(sinVerificar, 'alertas/usuario-1_7');
  await assertFails(updateDoc(referencia, { activa: false }));
  await assertSucceeds(deleteDoc(referencia));
});

test('alertas: máximo 50 por usuario desde la app (ranuras uid_0 a uid_49)', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertSucceeds(setDoc(doc(db, 'alertas/usuario-1_0'), alertaValida('usuario-1')));
  await assertSucceeds(setDoc(doc(db, 'alertas/usuario-1_49'), alertaValida('usuario-1')));
  for (const id of ['usuario-1_50', 'usuario-1_100', 'usuario-1_07', 'alerta-libre', 'usuario-2_0', 'usuario-1_0x']) {
    await assertFails(setDoc(doc(db, `alertas/${id}`), alertaValida('usuario-1')), id);
  }
});

test('#49: nadie escribe en editores, ni siquiera un editor activo', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'editores/editor-1'), { activo: true }),
  );

  const usuario = cuentaVerificada('usuario-1').firestore();
  await assertFails(
    setDoc(doc(usuario, 'editores/usuario-1'), { activo: true }),
  );

  const editor = cuentaVerificada('editor-1').firestore();
  await assertFails(
    setDoc(doc(editor, 'editores/editor-1'), { activo: true, rol: 'admin' }),
  );
  await assertFails(setDoc(doc(editor, 'editores/otro'), { activo: true }));
  await assertFails(deleteDoc(doc(editor, 'editores/editor-1')));
  // Su propio registro sí lo puede leer; el de otro no.
  await assertSucceeds(getDoc(doc(editor, 'editores/editor-1')));
  await assertFails(getDoc(doc(usuario, 'editores/editor-1')));
});

test('#49: nadie escribe ni lee el perfil de otra cuenta', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'usuarios/usuario-2'), {
      correo: 'otra@utez.edu.mx',
      nombre: 'Otra',
    }),
  );
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(getDoc(doc(db, 'usuarios/usuario-2')));
  await assertFails(
    setDoc(doc(db, 'usuarios/usuario-2'), {
      correo: 'intruso@utez.edu.mx',
      nombre: 'Intruso',
    }),
  );
});

// Avisos push (FCM): el token del dispositivo solo lo lee y escribe su dueño;
// `avisos` solo lo usa la API con Admin SDK.
function dispositivoValido(campos = {}) {
  return {
    token: 'token-fcm-de-prueba-0123456789abcdef',
    plataforma: 'android',
    actualizado: '2026-12-07T12:00:00.000Z',
    ...campos,
  };
}

test('dispositivos: el dueño crea, actualiza, lee y borra su token', async () => {
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  const propio = doc(db, 'dispositivos/usuario-1');
  await assertSucceeds(setDoc(propio, dispositivoValido()));
  await assertSucceeds(
    setDoc(propio, dispositivoValido({ token: 'otro-token-fcm-0123456789', plataforma: 'ios' })),
  );
  await assertSucceeds(getDoc(propio));
  await assertSucceeds(deleteDoc(propio));
});

test('dispositivos: nadie lee ni escribe el token de otra cuenta', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'dispositivos/usuario-2'), dispositivoValido()),
  );
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  const ajeno = doc(db, 'dispositivos/usuario-2');
  await assertFails(getDoc(ajeno));
  await assertFails(setDoc(ajeno, dispositivoValido()));
  await assertFails(deleteDoc(ajeno));
  await assertFails(setDoc(doc(db, 'dispositivos/usuario-3'), dispositivoValido()));

  const anonimo = ambiente.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(anonimo, 'dispositivos/usuario-2')));
  await assertFails(setDoc(doc(anonimo, 'dispositivos/usuario-2'), dispositivoValido()));
});

test('dispositivos: claves extra, token corto o largo y plataforma desconocida se rechazan', async () => {
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  const propio = doc(db, 'dispositivos/usuario-1');
  await assertFails(setDoc(propio, dispositivoValido({ uid: 'usuario-1' })));
  await assertFails(setDoc(propio, dispositivoValido({ token: 'corto' })));
  await assertFails(setDoc(propio, dispositivoValido({ token: 'x'.repeat(4097) })));
  await assertFails(setDoc(propio, dispositivoValido({ token: 12345 })));
  await assertFails(setDoc(propio, dispositivoValido({ plataforma: 'web' })));
  await assertFails(setDoc(propio, dispositivoValido({ actualizado: 'ayer' })));
  const { actualizado: _omitido, ...sinFecha } = dispositivoValido();
  await assertFails(setDoc(propio, sinFecha));
  await assertSucceeds(setDoc(propio, dispositivoValido({ token: 'x'.repeat(20) })));
  await assertSucceeds(setDoc(propio, dispositivoValido({ token: 'x'.repeat(4096) })));
});

test('avisos: ninguna cuenta los lee ni los escribe, ni siquiera el dueño de la alerta', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'avisos/usuario-1_0'), {
      clave: '100',
      precio_centavos: 45000,
      enviado: '2026-12-07T12:00:00.000Z',
    }),
  );
  const db = cuentaVerificada('usuario-1').firestore();
  const aviso = doc(db, 'avisos/usuario-1_0');
  await assertFails(getDoc(aviso));
  await assertFails(
    setDoc(aviso, { clave: '100', precio_centavos: 1, enviado: '2026-12-07T12:00:00.000Z' }),
  );
  await assertFails(deleteDoc(aviso));
  await assertFails(setDoc(doc(db, 'avisos/usuario-1_1'), { clave: '1' }));
});

test('#39: solo se crea en una ranura propia ({uid}_0 a {uid}_99)', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(setDoc(doc(db, 'reportes/libre'), reporteValido('usuario-1')));
  await assertFails(setDoc(doc(db, 'reportes/usuario-2_0'), reporteValido('usuario-1')));
  await assertFails(setDoc(doc(db, 'reportes/usuario-1_100'), reporteValido('usuario-1')));
  await assertSucceeds(setDoc(doc(db, 'reportes/usuario-1_99'), reporteValido('usuario-1')));
});

// D-17: la foto reducida del reporte se guarda en `fotos/{reporteId}`.
function fotoValida(uid, extra = {}) {
  return {
    uid,
    datos: Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]).toString('base64'),
    tipo: 'image/jpeg',
    creado: '2026-12-09T10:00:00.000Z',
    ...extra,
  };
}

// Crea con reglas desactivadas el reporte del que depende la foto.
async function sembrarReporte(id, uid) {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), `reportes/${id}`), reporteValido(uid)),
  );
}

test('D-17: con_foto es opcional y booleano en el reporte', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  // Ausente (reportes y APK anteriores) y booleano son válidos.
  await assertSucceeds(setDoc(doc(db, 'reportes/usuario-1_30'), reporteValido('usuario-1')));
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_31'), { ...reporteValido('usuario-1'), con_foto: true }),
  );
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_32'), { ...reporteValido('usuario-1'), con_foto: false }),
  );
  await assertSucceeds(updateDoc(doc(db, 'reportes/usuario-1_30'), { con_foto: true }));
  // No booleano: se rechaza al crear y al editar.
  for (const valor of ['true', 1, null, 'foto.jpg']) {
    await assertFails(
      setDoc(doc(db, 'reportes/usuario-1_33'), { ...reporteValido('usuario-1'), con_foto: valor }),
    );
    await assertFails(updateDoc(doc(db, 'reportes/usuario-1_30'), { con_foto: valor }));
  }
  // foto_url sigue rechazado aunque venga junto a con_foto.
  await assertFails(
    setDoc(doc(db, 'reportes/usuario-1_34'), {
      ...reporteValido('usuario-1'),
      con_foto: true,
      foto_url: 'fotos/usuario-1/r.jpg',
    }),
  );
});

test('D-17: el dueño crea su foto después de tener el reporte', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_0'), { ...reporteValido('usuario-1'), con_foto: true }),
  );
  await assertSucceeds(setDoc(doc(db, 'fotos/usuario-1_0'), fotoValida('usuario-1')));
});

test('D-17: sin reporte previo no se crea la foto', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(setDoc(doc(db, 'fotos/usuario-1_0'), fotoValida('usuario-1')));
});

test('D-17: no se crea la foto de un reporte de otro uid', async () => {
  // El reporte usuario-2_0 existe, pero es de usuario-2.
  await sembrarReporte('usuario-2_0', 'usuario-2');
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(setDoc(doc(db, 'fotos/usuario-2_0'), fotoValida('usuario-1')));
  await assertFails(setDoc(doc(db, 'fotos/usuario-2_0'), fotoValida('usuario-2')));
  // Una ranura propia cuyo reporte guardado es de otro uid.
  await sembrarReporte('usuario-1_1', 'usuario-2');
  await assertFails(setDoc(doc(db, 'fotos/usuario-1_1'), fotoValida('usuario-1')));
});

test('D-17: sin correo verificado no se crea ni se actualiza la foto', async () => {
  await sembrarReporte('usuario-1_2', 'usuario-1');
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'fotos/usuario-1_2'), fotoValida('usuario-1')),
  );
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  await assertFails(setDoc(doc(db, 'fotos/usuario-1_2'), fotoValida('usuario-1')));
  await assertFails(updateDoc(doc(db, 'fotos/usuario-1_2'), { datos: 'AAAA' }));
  // Leer y borrar lo propio no exige correo verificado.
  await assertSucceeds(getDoc(doc(db, 'fotos/usuario-1_2')));
  await assertSucceeds(deleteDoc(doc(db, 'fotos/usuario-1_2')));
});

test('D-17: datos de hasta 450000 caracteres pasan; uno más se rechaza', async () => {
  await sembrarReporte('usuario-1_3', 'usuario-1');
  const db = cuentaVerificada('usuario-1').firestore();
  await assertSucceeds(
    setDoc(doc(db, 'fotos/usuario-1_3'), fotoValida('usuario-1', { datos: 'A'.repeat(450000) })),
  );
  await assertFails(
    setDoc(doc(db, 'fotos/usuario-1_3'), fotoValida('usuario-1', { datos: 'A'.repeat(450001) })),
  );
  await assertFails(updateDoc(doc(db, 'fotos/usuario-1_3'), { datos: 'A'.repeat(450001) }));
});

test('D-17: la foto exige exactamente uid, datos, tipo y creado', async () => {
  await sembrarReporte('usuario-1_4', 'usuario-1');
  const db = cuentaVerificada('usuario-1').firestore();
  const referencia = doc(db, 'fotos/usuario-1_4');
  // Campo extra.
  await assertFails(setDoc(referencia, fotoValida('usuario-1', { url: 'https://x.test/f.jpg' })));
  // Campos faltantes, uno por uno.
  for (const campo of ['uid', 'datos', 'tipo', 'creado']) {
    const foto = fotoValida('usuario-1');
    delete foto[campo];
    await assertFails(setDoc(referencia, foto));
  }
  // Tipos equivocados.
  await assertFails(setDoc(referencia, fotoValida('usuario-1', { datos: 123 })));
  await assertFails(setDoc(referencia, fotoValida('usuario-1', { datos: '' })));
  await assertFails(setDoc(referencia, fotoValida('usuario-1', { creado: 'ayer' })));
  await assertSucceeds(setDoc(referencia, fotoValida('usuario-1')));
});

test('D-17: tipo distinto de image/jpeg se rechaza', async () => {
  await sembrarReporte('usuario-1_5', 'usuario-1');
  const db = cuentaVerificada('usuario-1').firestore();
  for (const tipo of ['image/png', 'image/webp', 'text/html', 'image/JPEG', '']) {
    await assertFails(setDoc(doc(db, 'fotos/usuario-1_5'), fotoValida('usuario-1', { tipo })));
  }
});

test('D-17: el id de la foto debe ser una ranura {uid}_0 a {uid}_99', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  for (const id of ['libre', 'usuario-1_100', 'usuario-1_', 'usuario-1_007']) {
    await sembrarReporte(id, 'usuario-1');
    await assertFails(setDoc(doc(db, `fotos/${id}`), fotoValida('usuario-1')));
  }
  await sembrarReporte('usuario-1_99', 'usuario-1');
  await assertSucceeds(setDoc(doc(db, 'fotos/usuario-1_99'), fotoValida('usuario-1')));
});

test('D-17: el uid de la foto debe ser el de la sesión', async () => {
  await sembrarReporte('usuario-1_6', 'usuario-1');
  const db = cuentaVerificada('usuario-1').firestore();
  await assertFails(setDoc(doc(db, 'fotos/usuario-1_6'), fotoValida('usuario-2')));
});

test('D-17: otro usuario no lee ni borra ni cambia la foto', async () => {
  await sembrarReporte('usuario-1_7', 'usuario-1');
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'fotos/usuario-1_7'), fotoValida('usuario-1')),
  );
  const ajeno = cuentaVerificada('usuario-2').firestore();
  const referencia = doc(ajeno, 'fotos/usuario-1_7');
  await assertFails(getDoc(referencia));
  await assertFails(deleteDoc(referencia));
  await assertFails(setDoc(referencia, fotoValida('usuario-2')));
  await assertFails(setDoc(referencia, fotoValida('usuario-1')));
  await assertFails(updateDoc(referencia, { datos: 'AAAA' }));
  // Sin sesión tampoco.
  const anonimo = ambiente.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(anonimo, 'fotos/usuario-1_7')));
});

test('D-17: el dueño lee, reemplaza (sin cambiar uid) y borra su foto', async () => {
  await sembrarReporte('usuario-1_8', 'usuario-1');
  const db = cuentaVerificada('usuario-1').firestore();
  const referencia = doc(db, 'fotos/usuario-1_8');

  await assertSucceeds(setDoc(referencia, fotoValida('usuario-1')));
  const leida = await assertSucceeds(getDoc(referencia));
  assert.equal(leida.data().tipo, 'image/jpeg');
  // Reemplazo completo y actualización parcial.
  await assertSucceeds(setDoc(referencia, fotoValida('usuario-1', { datos: 'QUJD' })));
  await assertSucceeds(updateDoc(referencia, { datos: 'REVG' }));
  assert.equal((await getDoc(referencia)).data().datos, 'REVG');
  // Cambiar el uid está prohibido.
  await assertFails(updateDoc(referencia, { uid: 'usuario-2' }));
  await assertSucceeds(deleteDoc(referencia));
  await ambiente.withSecurityRulesDisabled(async (contexto) => {
    const borrada = await getDoc(doc(contexto.firestore(), 'fotos/usuario-1_8'));
    assert.equal(borrada.exists(), false);
  });
});

test('D-17: la foto se puede borrar aunque el reporte ya se haya borrado', async () => {
  const db = cuentaVerificada('usuario-1').firestore();
  await assertSucceeds(
    setDoc(doc(db, 'reportes/usuario-1_9'), { ...reporteValido('usuario-1'), con_foto: true }),
  );
  await assertSucceeds(setDoc(doc(db, 'fotos/usuario-1_9'), fotoValida('usuario-1')));
  // Así borra la app: primero el reporte y después la foto.
  await assertSucceeds(deleteDoc(doc(db, 'reportes/usuario-1_9')));
  await assertSucceeds(deleteDoc(doc(db, 'fotos/usuario-1_9')));
});
