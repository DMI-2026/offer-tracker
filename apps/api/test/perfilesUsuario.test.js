// apps/api/test/perfilesUsuario.test.js
// #103: quien se registra o entra desde la web (por la API) también tiene su
// documento `usuarios/{uid}` con el mismo formato que escribe la app
// ({correo, nombre}, lo único que permiten las reglas). Todo con dobles: sin
// red, sin Firebase real y sin depender de variables de entorno.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { crearApp } = require('../src/app');
const {
  COLECCION_USUARIOS,
  documentoDePerfil,
  crearRepositorioPerfiles,
  guardarPerfilDesdeEntorno,
} = require('../src/db/perfilesRepositorio');

/** Firestore falso de la colección `usuarios`: create falla si ya existe. */
function crearFirestoreUsuarios({ iniciales = {}, crear } = {}) {
  const documentos = new Map(Object.entries(iniciales));
  let escrituras = 0;
  return {
    documentos,
    get escrituras() {
      return escrituras;
    },
    collection(nombre) {
      if (nombre !== COLECCION_USUARIOS) throw new Error(`colección inesperada: ${nombre}`);
      return {
        doc(id) {
          return {
            async create(datos) {
              if (crear) await crear(id, datos);
              if (documentos.has(id)) {
                const error = new Error('6 ALREADY_EXISTS: Document already exists');
                error.code = 6;
                throw error;
              }
              escrituras += 1;
              documentos.set(id, datos);
            },
            async set() {
              throw new Error('set no debe usarse: pisaría el perfil');
            },
          };
        },
      };
    },
  };
}

function respuesta(cuerpo, status = 200) {
  return { ok: status >= 200 && status < 300, status, json: async () => cuerpo };
}

/** Firebase Identity Toolkit falso: signUp/login devuelven el uid dado. */
function fetchFalso({ localId = 'uid-web-1', displayName, email } = {}) {
  return async (url, opciones) => {
    const cuerpo = JSON.parse(opciones.body || '{}');
    if (url.includes('accounts:signUp') || url.includes('accounts:signInWithPassword')) {
      return respuesta({
        idToken: 'id-token',
        refreshToken: 'refresh-token',
        expiresIn: '3600',
        localId,
        email: email === undefined ? cuerpo.email : email,
      });
    }
    if (url.includes('accounts:lookup')) {
      return respuesta({ users: [{ emailVerified: false, displayName }] });
    }
    return respuesta({});
  };
}

async function conApi({ fetchFn = fetchFalso(), guardarPerfil, registrarError, esperaPerfilMs } = {}) {
  const app = crearApp({
    limites: { global: 1000, auth: 1000, alertas: 1000 },
    verificarToken: async () => {
      throw new Error('no');
    },
    auth: {
      fetchFn,
      apiKey: 'api-key-prueba',
      revocar: async () => {},
      guardarPerfil,
      registrarError,
      esperaPerfilMs,
    },
  });
  const s = await new Promise((resolve) => {
    const srv = app.listen(0, () => resolve(srv));
  });
  const raiz = `http://127.0.0.1:${s.address().port}/api/auth`;
  const pedir = (ruta, cuerpo) =>
    fetch(`${raiz}${ruta}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(cuerpo),
    });
  return { pedir, cerrar: () => new Promise((resolve) => s.close(resolve)) };
}

const REGISTRO = { nombre: 'Ana Web', correo: 'ana@example.com', contrasena: 'Segura123!' };
const LOGIN = { correo: 'ana@example.com', contrasena: 'Segura123!' };

describe('perfil: documento usuarios/{uid}', () => {
  test('las claves son exactamente las que permite firestore.rules', () => {
    const reglas = fs.readFileSync(
      path.join(__dirname, '..', '..', 'mobile', 'firestore.rules'),
      'utf8',
    );
    const bloque = reglas.slice(reglas.indexOf('match /usuarios/{uid}'));
    const permitidas = JSON.parse(
      bloque.match(/hasOnly\((\[[^\]]*\])\)/)[1].replace(/'/g, '"'),
    );
    const documento = documentoDePerfil({ correo: 'ana@example.com', nombre: 'Ana' });
    assert.deepEqual(Object.keys(documento).sort(), [...permitidas].sort());
    assert.deepEqual(documento, { correo: 'ana@example.com', nombre: 'Ana' });
  });

  test('recorta el nombre a 60 caracteres sin partir emojis y limpia espacios y controles', () => {
    const largo = documentoDePerfil({ correo: 'a@example.com', nombre: 'x'.repeat(59) + '😀😀' });
    assert.ok(largo.nombre.length <= 60);
    assert.equal(largo.nombre, 'x'.repeat(59));
    assert.equal(
      documentoDePerfil({ correo: 'a@example.com', nombre: '  Ana \u0007  Web  ' }).nombre,
      'Ana Web',
    );
    assert.equal(documentoDePerfil({ correo: 'a@example.com' }).nombre, '');
    assert.equal(documentoDePerfil({ correo: 'a@example.com', nombre: 42 }).nombre, '');
  });

  test('un correo inválido o demasiado largo no produce documento', () => {
    assert.equal(documentoDePerfil({ correo: '', nombre: 'Ana' }), null);
    assert.equal(documentoDePerfil({ correo: 'no-es-correo', nombre: 'Ana' }), null);
    assert.equal(documentoDePerfil({ correo: `${'a'.repeat(250)}@example.com`, nombre: 'Ana' }), null);
    assert.equal(documentoDePerfil({ correo: 'a\n@example.com', nombre: 'Ana' }), null);
  });

  test('asegurar crea el perfil si falta y no pisa uno que ya existe', async () => {
    const db = crearFirestoreUsuarios({
      iniciales: { 'uid-app': { correo: 'app@example.com', nombre: 'Desde la app' } },
    });
    const repo = crearRepositorioPerfiles({ db });
    assert.equal(await repo.asegurar('uid-nuevo', { correo: 'n@example.com', nombre: 'N' }), true);
    assert.deepEqual(db.documentos.get('uid-nuevo'), { correo: 'n@example.com', nombre: 'N' });

    assert.equal(await repo.asegurar('uid-app', { correo: 'otro@example.com', nombre: 'Otro' }), false);
    assert.deepEqual(db.documentos.get('uid-app'), { correo: 'app@example.com', nombre: 'Desde la app' });
  });

  test('uid o correo inválidos no se escriben', async () => {
    const db = crearFirestoreUsuarios();
    const repo = crearRepositorioPerfiles({ db });
    for (const uid of ['', '   ', 'a/b', 'x'.repeat(129), undefined, 7]) {
      assert.equal(await repo.asegurar(uid, { correo: 'n@example.com', nombre: 'N' }), false);
    }
    assert.equal(await repo.asegurar('uid-1', { correo: 'malo', nombre: 'N' }), false);
    assert.equal(db.escrituras, 0);
    assert.equal(db.documentos.size, 0);
  });

  test('otros errores de Firestore sí suben (para registrarlos)', async () => {
    const db = crearFirestoreUsuarios({
      crear: async () => {
        const error = new Error('7 PERMISSION_DENIED');
        error.code = 7;
        throw error;
      },
    });
    const repo = crearRepositorioPerfiles({ db });
    await assert.rejects(repo.asegurar('uid-1', { correo: 'n@example.com', nombre: 'N' }));
  });

  test('sin ALERTAS_DB=firestore no hay perfil que guardar ni conexión', () => {
    let conexiones = 0;
    const obtenerDb = () => {
      conexiones += 1;
      return crearFirestoreUsuarios();
    };
    assert.equal(guardarPerfilDesdeEntorno({}, obtenerDb), null);
    assert.equal(guardarPerfilDesdeEntorno({ ALERTAS_DB: 'memoria' }, obtenerDb), null);
    assert.equal(conexiones, 0);
  });

  test('con ALERTAS_DB=firestore conecta hasta el primer uso y una sola vez', async () => {
    let conexiones = 0;
    const db = crearFirestoreUsuarios();
    const guardar = guardarPerfilDesdeEntorno({ ALERTAS_DB: 'firestore' }, () => {
      conexiones += 1;
      return db;
    });
    assert.equal(typeof guardar, 'function');
    assert.equal(conexiones, 0);
    await guardar('uid-1', { correo: 'a@example.com', nombre: 'A' });
    await guardar('uid-2', { correo: 'b@example.com', nombre: 'B' });
    assert.equal(conexiones, 1);
    assert.equal(db.documentos.size, 2);
  });
});

describe('perfil: registro y login por la API', () => {
  test('el registro crea usuarios/{localId} con el correo y el nombre', async () => {
    const db = crearFirestoreUsuarios();
    const api = await conApi({ guardarPerfil: crearRepositorioPerfiles({ db }).asegurar });
    try {
      const res = await api.pedir('/registro', REGISTRO);
      assert.equal(res.status, 201);
      assert.equal((await res.json()).localId, 'uid-web-1');
      assert.deepEqual(db.documentos.get('uid-web-1'), { correo: 'ana@example.com', nombre: 'Ana Web' });
    } finally {
      await api.cerrar();
    }
  });

  test('si guardar el perfil falla, el registro responde 201 igual y el log no lleva correo ni uid', async () => {
    const logs = [];
    let llamadas = 0;
    const comoSinPerfil = await conApi({ guardarPerfil: null });
    const conFallo = await conApi({
      guardarPerfil: async () => {
        llamadas += 1;
        const error = new Error('fallo con ana@example.com en usuarios/uid-web-1');
        error.code = 14;
        throw error;
      },
      registrarError: (...partes) => logs.push(partes.join(' ')),
    });
    try {
      const esperado = await (await comoSinPerfil.pedir('/registro', REGISTRO)).json();
      const res = await conFallo.pedir('/registro', REGISTRO);
      assert.equal(res.status, 201);
      // Mismo contrato de respuesta que sin perfil: la web no nota el fallo.
      assert.deepEqual(await res.json(), esperado);
      assert.equal(llamadas, 1);
      assert.equal(logs.length, 1);
      assert.match(logs[0], /perfil/);
      assert.doesNotMatch(logs[0], /ana@example\.com|uid-web-1|usuarios\//);
    } finally {
      await comoSinPerfil.cerrar();
      await conFallo.cerrar();
    }
  });

  test('si Firestore no contesta a tiempo, el registro no se queda esperando', async () => {
    const logs = [];
    const api = await conApi({
      guardarPerfil: () => new Promise(() => {}),
      registrarError: (...partes) => logs.push(partes.join(' ')),
      esperaPerfilMs: 50,
    });
    try {
      const res = await api.pedir('/registro', REGISTRO);
      assert.equal(res.status, 201);
      assert.equal(logs.length, 1);
      assert.doesNotMatch(logs[0], /ana@example\.com|uid-web-1/);
    } finally {
      await api.cerrar();
    }
  });

  test('el login crea el perfil que le falta con el displayName de Firebase', async () => {
    const db = crearFirestoreUsuarios();
    const api = await conApi({
      fetchFn: fetchFalso({ localId: 'uid-viejo', displayName: 'Cuenta Vieja' }),
      guardarPerfil: crearRepositorioPerfiles({ db }).asegurar,
    });
    try {
      const res = await api.pedir('/login', LOGIN);
      assert.equal(res.status, 200);
      assert.equal((await res.json()).displayName, 'Cuenta Vieja');
      assert.deepEqual(db.documentos.get('uid-viejo'), { correo: 'ana@example.com', nombre: 'Cuenta Vieja' });
    } finally {
      await api.cerrar();
    }
  });

  test('sin displayName el login crea el perfil con nombre vacío', async () => {
    const db = crearFirestoreUsuarios();
    const api = await conApi({ guardarPerfil: crearRepositorioPerfiles({ db }).asegurar });
    try {
      const res = await api.pedir('/login', LOGIN);
      assert.equal(res.status, 200);
      assert.deepEqual(db.documentos.get('uid-web-1'), { correo: 'ana@example.com', nombre: '' });
    } finally {
      await api.cerrar();
    }
  });

  test('el login no pisa un perfil que ya existe', async () => {
    const original = { correo: 'ana@example.com', nombre: 'Nombre de la app' };
    const db = crearFirestoreUsuarios({ iniciales: { 'uid-web-1': { ...original } } });
    const logs = [];
    const api = await conApi({
      fetchFn: fetchFalso({ displayName: 'Otro nombre' }),
      guardarPerfil: crearRepositorioPerfiles({ db }).asegurar,
      registrarError: (...partes) => logs.push(partes.join(' ')),
    });
    try {
      const res = await api.pedir('/login', LOGIN);
      assert.equal(res.status, 200);
      assert.deepEqual(db.documentos.get('uid-web-1'), original);
      assert.equal(db.escrituras, 0);
      // «Ya existe» es el caso normal, no un fallo.
      assert.deepEqual(logs, []);
    } finally {
      await api.cerrar();
    }
  });

  test('si guardar el perfil falla en el login, la sesión se entrega igual', async () => {
    const logs = [];
    const api = await conApi({
      guardarPerfil: async () => {
        throw new Error('sin red con ana@example.com');
      },
      registrarError: (...partes) => logs.push(partes.join(' ')),
    });
    try {
      const res = await api.pedir('/login', LOGIN);
      assert.equal(res.status, 200);
      assert.equal((await res.json()).idToken, 'id-token');
      assert.equal(logs.length, 1);
      assert.doesNotMatch(logs[0], /ana@example\.com|uid-web-1/);
    } finally {
      await api.cerrar();
    }
  });

  test('datos inválidos de Firebase (sin uid o correo raro) no se escriben', async () => {
    const db = crearFirestoreUsuarios();
    const guardarPerfil = crearRepositorioPerfiles({ db }).asegurar;
    const casos = [
      fetchFalso({ localId: '' }),
      fetchFalso({ localId: 'a/b' }),
      fetchFalso({ email: 'no-es-correo' }),
    ];
    for (const fetchFn of casos) {
      const api = await conApi({ fetchFn, guardarPerfil });
      try {
        assert.equal((await api.pedir('/registro', REGISTRO)).status, 201);
        assert.equal((await api.pedir('/login', LOGIN)).status, 200);
      } finally {
        await api.cerrar();
      }
    }
    assert.equal(db.escrituras, 0);
  });

  test('un registro rechazado por validación no escribe perfil', async () => {
    let llamadas = 0;
    const api = await conApi({
      guardarPerfil: async () => {
        llamadas += 1;
      },
    });
    try {
      const res = await api.pedir('/registro', { ...REGISTRO, contrasena: '123' });
      assert.equal(res.status, 400);
      const login = await api.pedir('/login', { correo: 'malo', contrasena: 'x' });
      assert.equal(login.status, 400);
      assert.equal(llamadas, 0);
    } finally {
      await api.cerrar();
    }
  });
});
