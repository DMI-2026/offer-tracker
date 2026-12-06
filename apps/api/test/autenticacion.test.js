// apps/api/test/autenticacion.test.js
// #52: el middleware de token y la verificación con Firebase, sin red ni
// credenciales reales (el verificador y el cliente de Auth son dobles).
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const {
  middlewareVerificarToken,
  verificarConFirebase,
  revocarTokens,
} = require('../src/servicios/autenticacionServicio');

/** Ejecuta el middleware con una cabecera y devuelve lo que respondió. */
async function ejecutar(cabecera, verificarToken) {
  const req = { get: (nombre) => (nombre === 'authorization' ? cabecera : undefined) };
  const salida = { status: null, cuerpo: null, siguiente: false };
  const res = {
    status(codigo) {
      salida.status = codigo;
      return this;
    },
    json(cuerpo) {
      salida.cuerpo = cuerpo;
      return this;
    },
  };
  await middlewareVerificarToken({ verificarToken })(req, res, () => {
    salida.siguiente = true;
  });
  return { ...salida, req };
}

function errorConCodigo(code) {
  const error = new Error(`fallo ${code}`);
  error.code = code;
  return error;
}

describe('#52: middlewareVerificarToken', () => {
  test('un token válido deja pasar con la identidad verificada', async () => {
    const vistos = [];
    const identidad = { uid: 'uid-1', correo: 'a@b.com', correoVerificado: true };
    const r = await ejecutar('Bearer   token-ok  ', async (token) => {
      vistos.push(token);
      return identidad;
    });
    assert.equal(r.siguiente, true);
    assert.equal(r.status, null);
    assert.deepEqual(r.req.usuario, identidad);
    assert.deepEqual(vistos, ['token-ok']);
  });

  for (const [caso, cabecera] of [
    ['sin cabecera', undefined],
    ['esquema distinto de Bearer', 'Basic dXNyOmNsYXZl'],
    ['Bearer sin token', 'Bearer    '],
    ['bearer en minúsculas', 'bearer token-ok'],
  ]) {
    test(`${caso}: 401 sin llamar al verificador`, async () => {
      let llamadas = 0;
      const r = await ejecutar(cabecera, async () => {
        llamadas += 1;
      });
      assert.equal(r.status, 401);
      assert.deepEqual(r.cuerpo, { error: 'Se requiere un token de sesión.' });
      assert.equal(r.siguiente, false);
      assert.equal(llamadas, 0);
    });
  }

  test('un token rechazado responde 401 y no deja pasar', async () => {
    const r = await ejecutar('Bearer vencido', async () => {
      throw errorConCodigo('auth/id-token-expired');
    });
    assert.equal(r.status, 401);
    assert.deepEqual(r.cuerpo, { error: 'Token inválido o expirado.' });
    assert.equal(r.siguiente, false);
    assert.equal(r.req.usuario, undefined);
  });

  test('un token revocado responde 401', async () => {
    const r = await ejecutar('Bearer revocado', async () => {
      throw errorConCodigo('auth/id-token-revoked');
    });
    assert.equal(r.status, 401);
  });

  test('sin credencial del servidor responde 500 sin dar detalles', async () => {
    const r = await ejecutar('Bearer token-ok', async () => {
      const error = new Error('Firebase Admin no configurado');
      error.codigo = 'CONFIG';
      throw error;
    });
    assert.equal(r.status, 500);
    assert.deepEqual(r.cuerpo, { error: 'Error de configuración del servidor.' });
  });

  for (const code of ['app/network-error', 'app/network-timeout', 'auth/internal-error']) {
    test(`${code} responde 503 para que el cliente no cierre la sesión`, async () => {
      const r = await ejecutar('Bearer token-ok', async () => {
        throw errorConCodigo(code);
      });
      assert.equal(r.status, 503);
      assert.deepEqual(r.cuerpo, { error: 'Servicio de autenticación no disponible.' });
      assert.equal(r.siguiente, false);
    });
  }
});

/** Doble del cliente de Firebase Auth que registra cada llamada. */
function authFalso({ decodificado, error } = {}) {
  const llamadas = [];
  return {
    llamadas,
    async verifyIdToken(token, revisarRevocacion) {
      llamadas.push(['verifyIdToken', token, revisarRevocacion]);
      if (error) throw error;
      return decodificado;
    },
    async revokeRefreshTokens(uid) {
      llamadas.push(['revokeRefreshTokens', uid]);
    },
  };
}

describe('#52: verificarConFirebase', () => {
  test('verifica revisando la revocación y devuelve solo uid, correo y verificación', async () => {
    const auth = authFalso({
      decodificado: { uid: 'uid-1', email: 'a@b.com', email_verified: true, admin: true },
    });
    const usuario = await verificarConFirebase('token-ok', { auth });
    assert.deepEqual(usuario, { uid: 'uid-1', correo: 'a@b.com', correoVerificado: true });
    assert.deepEqual(auth.llamadas, [['verifyIdToken', 'token-ok', true]]);
  });

  test('sin correo o con verificación que no es true queda sin verificar', async () => {
    const auth = authFalso({ decodificado: { uid: 'uid-2', email_verified: 'true' } });
    const usuario = await verificarConFirebase('token-ok', { auth });
    assert.deepEqual(usuario, { uid: 'uid-2', correo: '', correoVerificado: false });
  });

  test('si Firebase rechaza el token, el error llega al middleware con su código', async () => {
    const auth = authFalso({ error: errorConCodigo('auth/argument-error') });
    await assert.rejects(verificarConFirebase('basura', { auth }), { code: 'auth/argument-error' });
  });
});

describe('#52: revocarTokens', () => {
  test('revoca los tokens del uid dado', async () => {
    const auth = authFalso();
    await revocarTokens('uid-1', { auth });
    assert.deepEqual(auth.llamadas, [['revokeRefreshTokens', 'uid-1']]);
  });

  test('sin uid no llama a Firebase', async () => {
    const auth = authFalso();
    await revocarTokens('', { auth });
    await revocarTokens(undefined, { auth });
    assert.deepEqual(auth.llamadas, []);
  });
});
