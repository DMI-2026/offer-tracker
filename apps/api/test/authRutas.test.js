const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { crearApp } = require('../src/app');

function respuesta(cuerpo, status = 200) {
  return { ok: status >= 200 && status < 300, status, json: async () => cuerpo };
}

function fetchFalso() {
  return async (url, opciones) => {
    const cuerpo = JSON.parse(opciones.body || '{}');
    if (url.includes('accounts:signUp')) {
      if (cuerpo.email === 'existe@example.com') {
        return respuesta({ error: { message: 'EMAIL_EXISTS' } }, 400);
      }
      if (cuerpo.email === 'raro@example.com') {
        return respuesta({ error: { message: 'OPERATION_NOT_ALLOWED' } }, 400);
      }
      return respuesta({
        idToken: 'id-token',
        refreshToken: 'refresh-token',
        expiresIn: '3600',
        localId: 'uid-1',
        email: cuerpo.email,
      });
    }
    if (url.includes('accounts:signInWithPassword')) {
      if (cuerpo.email === 'deshabilitada@example.com') {
        return respuesta({ error: { message: 'USER_DISABLED' } }, 400);
      }
      if (cuerpo.password !== 'Segura123!') {
        return respuesta({ error: { message: 'INVALID_LOGIN_CREDENTIALS' } }, 400);
      }
      return respuesta({
        idToken: 'id-token',
        refreshToken: 'refresh-token',
        expiresIn: '3600',
        localId: 'uid-1',
        email: cuerpo.email,
        emailVerified: false,
      });
    }
    if (url.includes('accounts:sendOobCode')) return respuesta({ email: cuerpo.email });
    if (url.includes('accounts:update')) return respuesta({ displayName: cuerpo.displayName });
    return respuesta({});
  };
}

let servidor;
let base;
let revocados = 0;

before(async () => {
  const app = crearApp({
    limites: { global: 1000, auth: 1000, alertas: 1000 },
    verificarToken: async (token) => {
      if (token !== 'token-ok') throw new Error('no');
      return { uid: 'uid-1', correo: 'a@b.com', correoVerificado: true };
    },
    auth: {
      fetchFn: fetchFalso(),
      apiKey: 'api-key-prueba',
      revocar: async () => { revocados += 1; },
      // Sin perfil de Firestore: no depende de ALERTAS_DB del ambiente (#52, #103).
      guardarPerfil: null,
    },
  });
  await new Promise((resolve) => {
    servidor = app.listen(0, () => {
      base = `http://127.0.0.1:${servidor.address().port}`;
      resolve();
    });
  });
});

after(async () => {
  await new Promise((resolve) => servidor.close(resolve));
});

describe('API auth (puente Firebase)', () => {
  test('registro válido devuelve tokens y crea la cuenta en Firebase', async () => {
    const res = await fetch(`${base}/api/auth/registro`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ nombre: 'Kuki', correo: 'nuevo@example.com', contrasena: 'Segura123!' }),
    });
    assert.equal(res.status, 201);
    const datos = await res.json();
    assert.equal(datos.email, 'nuevo@example.com');
    assert.equal(datos.displayName, 'Kuki');
    assert.equal(datos.idToken, 'id-token');
  });

  test('correo duplicado responde 409 (EMAIL_EXISTS)', async () => {
    const res = await fetch(`${base}/api/auth/registro`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ nombre: 'Kuki', correo: 'existe@example.com', contrasena: 'Segura123!' }),
    });
    assert.equal(res.status, 409);
    const datos = await res.json();
    assert.equal(datos.codigo, 'EMAIL_EXISTS');
  });

  test('registro con contraseña débil responde 400 antes de llamar a Firebase', async () => {
    const res = await fetch(`${base}/api/auth/registro`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ nombre: 'Kuki', correo: 'nuevo@example.com', contrasena: '123456' }),
    });
    assert.equal(res.status, 400);
    assert.equal((await res.json()).codigo, 'VALIDACION');
  });

  test('login incorrecto responde 401 sin revelar si el correo existe', async () => {
    const res = await fetch(`${base}/api/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ correo: 'nuevo@example.com', contrasena: 'incorrecta1' }),
    });
    assert.equal(res.status, 401);
    const datos = await res.json();
    assert.equal(datos.error, 'No se pudo completar el acceso.');
  });

  test('una cuenta deshabilitada responde igual que una contraseña incorrecta', async () => {
    const pedir = (correo) =>
      fetch(`${base}/api/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ correo, contrasena: 'incorrecta1' }),
      });
    const deshabilitada = await pedir('deshabilitada@example.com');
    const incorrecta = await pedir('nuevo@example.com');

    assert.equal(deshabilitada.status, 401);
    assert.equal(incorrecta.status, 401);
    assert.deepEqual(await deshabilitada.json(), await incorrecta.json());
  });

  test('los códigos internos de Firebase no llegan al cliente', async () => {
    const res = await fetch(`${base}/api/auth/registro`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ nombre: 'Kuki', correo: 'raro@example.com', contrasena: 'Segura123!' }),
    });
    const datos = await res.json();
    assert.equal(datos.codigo, 'ERROR');
    assert.doesNotMatch(JSON.stringify(datos), /OPERATION_NOT_ALLOWED/);
  });

  test('recuperación responde siempre igual, exista o no la cuenta', async () => {
    const res = await fetch(`${base}/api/auth/recuperar`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ correo: 'no-existe@example.com' }),
    });
    assert.equal(res.status, 200);
    assert.match((await res.json()).mensaje, /Si el correo existe/);
  });

  test('/yo exige token y devuelve la identidad verificada', async () => {
    const sin = await fetch(`${base}/api/auth/yo`);
    assert.equal(sin.status, 401);
    const con = await fetch(`${base}/api/auth/yo`, { headers: { Authorization: 'Bearer token-ok' } });
    assert.equal(con.status, 200);
    assert.equal((await con.json()).uid, 'uid-1');
  });

  test('cerrar sesión revoca los tokens del usuario', async () => {
    const res = await fetch(`${base}/api/auth/cerrar`, {
      method: 'POST',
      headers: { Authorization: 'Bearer token-ok' },
    });
    assert.equal(res.status, 200);
    assert.equal(revocados, 1);
  });
});

describe('API auth sin configuración', () => {
  test('no revela que falta la API key de Firebase', async () => {
    const app = crearApp({
      limites: { global: 1000, auth: 1000, alertas: 1000 },
      verificarToken: async () => { throw new Error('no'); },
      auth: { fetchFn: fetchFalso(), apiKey: '', guardarPerfil: null },
    });
    const servidorSinConfig = await new Promise((resolve) => {
      const s = app.listen(0, () => resolve(s));
    });
    try {
      const res = await fetch(
        `http://127.0.0.1:${servidorSinConfig.address().port}/api/auth/login`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ correo: 'nuevo@example.com', contrasena: 'Segura123!' }),
        },
      );
      assert.equal(res.status, 503);
      const datos = await res.json();
      assert.equal(datos.codigo, 'ERROR');
      assert.doesNotMatch(JSON.stringify(datos), /SIN_CONFIG/);
    } finally {
      await new Promise((resolve) => servidorSinConfig.close(resolve));
    }
  });
});

/** Levanta la API con un fetch falso propio y devuelve una función para pedir. */
async function conApi(fetchFn, { apiKey = 'api-key-prueba', verificarToken } = {}) {
  const app = crearApp({
    limites: { global: 1000, auth: 1000, alertas: 1000 },
    verificarToken:
      verificarToken ||
      (async (token) => {
        if (token !== 'token-ok') throw new Error('no');
        return { uid: 'uid-1', correo: 'a@b.com', correoVerificado: false };
      }),
    auth: { fetchFn, apiKey, revocar: async () => {}, guardarPerfil: null },
  });
  const s = await new Promise((resolve) => {
    const srv = app.listen(0, () => resolve(srv));
  });
  const raiz = `http://127.0.0.1:${s.address().port}/api/auth`;
  const pedir = (ruta, cuerpo, cabeceras = {}) =>
    fetch(`${raiz}${ruta}`, {
      method: cuerpo === undefined ? 'GET' : 'POST',
      headers: { 'Content-Type': 'application/json', ...cabeceras },
      body: cuerpo === undefined ? undefined : JSON.stringify(cuerpo),
    });
  return { pedir, cerrar: () => new Promise((resolve) => s.close(resolve)) };
}

const fallaFirebase = (mensaje) => respuesta({ error: { message: mensaje } }, 400);
const cuentaCreada = (cuerpo) =>
  respuesta({ idToken: 'id-token', refreshToken: 'r', expiresIn: '3600', localId: 'uid-1', email: cuerpo.email });

describe('API auth: errores con detalle y verificación', () => {
  test('un código de Firebase con « : detalle» conserva su estado y su código', async () => {
    const api = await conApi(async () =>
      fallaFirebase('TOO_MANY_ATTEMPTS_TRY_LATER : Access to this account has been temporarily disabled'),
    );
    try {
      const res = await api.pedir('/login', { correo: 'ana@example.com', contrasena: 'Segura123!' });
      assert.equal(res.status, 429);
      const datos = await res.json();
      assert.equal(datos.codigo, 'TOO_MANY_ATTEMPTS_TRY_LATER');
      assert.doesNotMatch(JSON.stringify(datos), /temporarily/);
    } finally {
      await api.cerrar();
    }
  });

  test('la política de contraseñas de Firebase llega como 400 con su código', async () => {
    const api = await conApi(async () =>
      fallaFirebase('PASSWORD_DOES_NOT_MEET_REQUIREMENTS : Missing password requirements: [x]'),
    );
    try {
      const res = await api.pedir('/registro', { nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' });
      assert.equal(res.status, 400);
      assert.equal((await res.json()).codigo, 'PASSWORD_DOES_NOT_MEET_REQUIREMENTS');
    } finally {
      await api.cerrar();
    }
  });

  test('registro informa si el correo de verificación no salió', async () => {
    const api = await conApi(async (url, opciones) => {
      if (url.includes('accounts:signUp')) return cuentaCreada(JSON.parse(opciones.body));
      if (url.includes('accounts:sendOobCode')) return fallaFirebase('QUOTA_EXCEEDED');
      return respuesta({});
    });
    try {
      const res = await api.pedir('/registro', { nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' });
      assert.equal(res.status, 201);
      assert.equal((await res.json()).verificacionEnviada, false);
    } finally {
      await api.cerrar();
    }
  });

  test('registro rechaza una contraseña que contiene el correo', async () => {
    let llamadas = 0;
    const api = await conApi(async () => {
      llamadas += 1;
      return respuesta({});
    });
    try {
      const res = await api.pedir('/registro', {
        nombre: 'Ana',
        correo: 'anagarcia@example.com',
        contrasena: 'Anagarcia1!',
      });
      assert.equal(res.status, 400);
      assert.equal(llamadas, 0);
    } finally {
      await api.cerrar();
    }
  });

  test('login acepta contraseñas largas y refleja el correo verificado', async () => {
    const larga = 'a'.repeat(100);
    let enviada = '';
    const api = await conApi(async (url, opciones) => {
      const cuerpo = JSON.parse(opciones.body);
      if (url.includes('signInWithPassword')) {
        enviada = cuerpo.password;
        return respuesta({ idToken: 'id-token', refreshToken: 'r', expiresIn: '3600', localId: 'uid-1', email: cuerpo.email });
      }
      if (url.includes('accounts:lookup')) return respuesta({ users: [{ emailVerified: true, displayName: 'Ana' }] });
      return respuesta({});
    });
    try {
      const res = await api.pedir('/login', { correo: 'ana@example.com', contrasena: larga });
      assert.equal(res.status, 200);
      const datos = await res.json();
      assert.equal(enviada, larga);
      assert.equal(datos.emailVerified, true);
      assert.equal(datos.displayName, 'Ana');
    } finally {
      await api.cerrar();
    }
  });

  test('/yo lee la verificación del perfil, no del token (que puede ser viejo)', async () => {
    const api = await conApi(async (url) =>
      url.includes('accounts:lookup') ? respuesta({ users: [{ emailVerified: true }] }) : respuesta({}),
    );
    try {
      const res = await api.pedir('/yo', undefined, { Authorization: 'Bearer token-ok' });
      assert.equal(res.status, 200);
      assert.equal((await res.json()).correoVerificado, true);
    } finally {
      await api.cerrar();
    }
  });

  test('/yo usa el dato del token si el perfil no responde', async () => {
    const api = await conApi(async () => {
      throw new TypeError('sin red');
    });
    try {
      const res = await api.pedir('/yo', undefined, { Authorization: 'Bearer token-ok' });
      assert.equal(res.status, 200);
      assert.equal((await res.json()).correoVerificado, false);
    } finally {
      await api.cerrar();
    }
  });
});

describe('API auth: olvidé mi contraseña', () => {
  test('pide los correos a Firebase en español', async () => {
    const idiomas = [];
    const api = await conApi(async (url, opciones) => {
      if (url.includes('accounts:sendOobCode')) idiomas.push(opciones.headers['X-Firebase-Locale']);
      return url.includes('accounts:signUp') ? cuentaCreada(JSON.parse(opciones.body)) : respuesta({});
    });
    try {
      await api.pedir('/recuperar', { correo: 'ana@example.com' });
      await api.pedir('/registro', { nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' });
      assert.deepEqual(idiomas, ['es', 'es']);
    } finally {
      await api.cerrar();
    }
  });

  test('una cuenta inexistente o deshabilitada responde igual que una que existe', async () => {
    for (const codigo of ['EMAIL_NOT_FOUND', 'USER_DISABLED']) {
      const api = await conApi(async () => fallaFirebase(codigo));
      try {
        const res = await api.pedir('/recuperar', { correo: 'nadie@example.com' });
        assert.equal(res.status, 200, codigo);
        assert.match((await res.json()).mensaje, /Si el correo existe/, codigo);
      } finally {
        await api.cerrar();
      }
    }
  });

  test('sin red con Firebase o sin configuración responde 503, no un falso «enviado»', async () => {
    for (const [nombre, fetchFn, apiKey] of [
      ['sin red', async () => { throw new TypeError('sin red'); }, 'api-key-prueba'],
      ['sin API key', async () => respuesta({}), ''],
    ]) {
      const api = await conApi(fetchFn, { apiKey });
      try {
        const res = await api.pedir('/recuperar', { correo: 'ana@example.com' });
        assert.equal(res.status, 503, nombre);
        assert.doesNotMatch(JSON.stringify(await res.json()), /Si el correo existe|SIN_CONFIG/, nombre);
      } finally {
        await api.cerrar();
      }
    }
  });

  test('demasiados intentos responde 429', async () => {
    const api = await conApi(async () => fallaFirebase('TOO_MANY_ATTEMPTS_TRY_LATER'));
    try {
      const res = await api.pedir('/recuperar', { correo: 'ana@example.com' });
      assert.equal(res.status, 429);
    } finally {
      await api.cerrar();
    }
  });
});
