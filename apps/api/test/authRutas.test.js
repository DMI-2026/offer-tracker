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
      auth: { fetchFn: fetchFalso(), apiKey: '' },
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
