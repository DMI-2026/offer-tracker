// apps/web/tests/auth-flujos.test.js
// Flujos de cuenta de js/auth.js (registro, login, olvidé mi contraseña,
// renovación y cierre de sesión) en un contexto aislado con un fetch y un
// localStorage falsos. No se llama a ningún servicio real.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const leer = (relativo) => fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
const CLAVE = 'cazaofertas.auth.v1';
const esperarMicrotareas = () => new Promise((resolve) => setImmediate(resolve));

const json = (datos, status = 200) => ({ ok: status < 400, status, json: async () => datos });
const errorFirebase = (mensaje) => json({ error: { message: mensaje } }, 400);

/**
 * Carga auth.js como en el navegador. `responder(url, cuerpo)` decide qué
 * contesta la red; si lanza, simula estar sin conexión.
 */
function cargarAuth({ responder = () => json({}), backend = '', almacen = {}, sesiones = {} } = {}) {
  const pedidas = [];
  const contexto = {
    AbortSignal,
    Date,
    window: {
      CAZA_FIREBASE: { apiKey: 'llave-prueba', projectId: 'proyecto' },
      CAZA_API_URL: backend,
    },
    localStorage: {
      getItem: (k) => (k in almacen ? almacen[k] : null),
      setItem: (k, v) => (almacen[k] = String(v)),
      removeItem: (k) => delete almacen[k],
    },
    sessionStorage: {
      getItem: (k) => (k in sesiones ? sesiones[k] : null),
      setItem: (k, v) => (sesiones[k] = String(v)),
      removeItem: (k) => delete sesiones[k],
    },
    async fetch(url, opciones = {}) {
      let cuerpo = opciones.body;
      try {
        cuerpo = JSON.parse(opciones.body);
      } catch (error) {}
      const autorizacion = (opciones.headers || {}).Authorization || '';
      pedidas.push({ url, cuerpo, autorizacion, cabeceras: opciones.headers || {} });
      return responder(url, cuerpo);
    },
  };
  contexto.globalThis = contexto;
  vm.createContext(contexto);
  vm.runInContext(leer('js/dominio/validacion.js'), contexto);
  vm.runInContext(leer('js/auth.js'), contexto);
  return { Auth: contexto.CazaAuth, pedidas, almacen, sesiones };
}

/** Sesión guardada con un idToken vencido hace una hora. */
function sesionVencida() {
  return {
    [CLAVE]: JSON.stringify({
      idToken: 'token-viejo',
      refreshToken: 'refresh-1',
      expira: Date.now() - 3600000,
      uid: 'u1',
      correo: 'ana@example.com',
      nombre: 'Ana',
      verificado: false,
      recordar: true,
    }),
  };
}

const sinRed = () => {
  throw new TypeError('Failed to fetch');
};

describe('auth: códigos de error de Firebase con detalle', () => {
  test('un código con « : detalle» se traduce igual que el código solo', () => {
    const { Auth } = cargarAuth();
    assert.equal(
      Auth.mapearError({ codigo: 'TOO_MANY_ATTEMPTS_TRY_LATER : Access to this account has been temporarily disabled' }),
      Auth.mapearError({ codigo: 'TOO_MANY_ATTEMPTS_TRY_LATER' }),
    );
    assert.equal(
      Auth.mapearError({ codigo: 'WEAK_PASSWORD : Password should be at least 6 characters' }),
      'La contraseña es demasiado débil.',
    );
  });

  test('la petición devuelve el código limpio, sin el detalle en inglés', async () => {
    const { Auth } = cargarAuth({
      responder: () => errorFirebase('PASSWORD_DOES_NOT_MEET_REQUIREMENTS : Missing password requirements: [x]'),
    });
    await assert.rejects(
      Auth.registrar({ nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' }),
      { codigo: 'PASSWORD_DOES_NOT_MEET_REQUIREMENTS' },
    );
  });

  test('un correo que Firebase rechaza muestra «Correo inválido.»', () => {
    const { Auth } = cargarAuth();
    assert.equal(Auth.mapearError({ codigo: 'INVALID_EMAIL' }), 'Correo inválido.');
  });
});

describe('auth: registro', () => {
  test('rechaza una contraseña que contiene el correo antes de llamar a Firebase', async () => {
    const { Auth, pedidas } = cargarAuth();
    await assert.rejects(
      Auth.registrar({ nombre: 'Ana', correo: 'anagarcia@example.com', contrasena: 'Anagarcia1!' }),
      { codigo: 'VALIDACION', mensaje: 'La contraseña no debe contener tu correo.' },
    );
    assert.equal(pedidas.length, 0);
  });

  test('informa si el correo de verificación no se pudo enviar', async () => {
    const { Auth, sesiones } = cargarAuth({
      responder: (url) => {
        if (url.includes('accounts:signUp')) {
          return json({ idToken: 't', refreshToken: 'r', expiresIn: '3600', localId: 'u1', email: 'ana@example.com' });
        }
        if (url.includes('accounts:sendOobCode')) return errorFirebase('QUOTA_EXCEEDED');
        return json({});
      },
    });

    const sesion = await Auth.registrar({ nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' });

    assert.equal(sesion.verificacionEnviada, false);
    assert.equal(sesion.uid, 'u1');
    // El aviso es para este momento; no se guarda con la sesión.
    assert.equal('verificacionEnviada' in JSON.parse(sesiones[CLAVE]), false);
  });

  test('si el correo de verificación salió, lo dice', async () => {
    const { Auth } = cargarAuth({
      responder: (url) =>
        url.includes('accounts:signUp')
          ? json({ idToken: 't', refreshToken: 'r', localId: 'u1' })
          : json({}),
    });
    const sesion = await Auth.registrar({ nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' });
    assert.equal(sesion.verificacionEnviada, true);
  });

  test('con la API, toma el resultado del envío que reporta el backend', async () => {
    const { Auth, pedidas } = cargarAuth({
      backend: 'https://api.test',
      responder: () => json({ idToken: 't', refreshToken: 'r', localId: 'u1', verificacionEnviada: false }),
    });
    const sesion = await Auth.registrar({ nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' });
    assert.equal(pedidas[0].url, 'https://api.test/api/auth/registro');
    assert.equal(sesion.verificacionEnviada, false);
  });
});

describe('auth: inicio de sesión', () => {
  test('acepta contraseñas de más de 64 caracteres (cuentas creadas fuera de la web)', async () => {
    const larga = 'a'.repeat(100);
    const { Auth, pedidas } = cargarAuth({
      responder: (url) =>
        url.includes('signInWithPassword') ? json({ idToken: 't', refreshToken: 'r', localId: 'u1' }) : json({ users: [] }),
    });
    await Auth.iniciarSesion({ correo: 'ana@example.com', contrasena: larga });
    assert.equal(pedidas[0].cuerpo.password, larga);
  });

  test('refleja si el correo ya está verificado (signIn no lo trae)', async () => {
    const { Auth, sesiones } = cargarAuth({
      responder: (url) => {
        if (url.includes('signInWithPassword')) {
          return json({ idToken: 't', refreshToken: 'r', localId: 'u1', email: 'ana@example.com', displayName: '' });
        }
        if (url.includes('accounts:lookup')) return json({ users: [{ emailVerified: true, displayName: 'Ana' }] });
        return json({});
      },
    });

    const sesion = await Auth.iniciarSesion({ correo: 'ana@example.com', contrasena: 'Segura123!' });

    assert.equal(sesion.verificado, true);
    assert.equal(sesion.nombre, 'Ana');
    assert.equal(JSON.parse(sesiones[CLAVE]).verificado, true);
  });

  test('si la consulta del perfil falla, la sesión entra igual', async () => {
    const { Auth } = cargarAuth({
      responder: (url) => {
        if (url.includes('signInWithPassword')) return json({ idToken: 't', refreshToken: 'r', localId: 'u1' });
        throw new TypeError('Failed to fetch');
      },
    });
    const sesion = await Auth.iniciarSesion({ correo: 'ana@example.com', contrasena: 'Segura123!' });
    assert.equal(sesion.uid, 'u1');
    assert.equal(sesion.verificado, false);
  });
});

describe('auth: olvidé mi contraseña', () => {
  test('una cuenta inexistente o deshabilitada responde igual que una que existe', async () => {
    for (const codigo of ['EMAIL_NOT_FOUND', 'USER_DISABLED']) {
      const { Auth } = cargarAuth({ responder: () => errorFirebase(codigo) });
      await Auth.recuperarContrasena('nadie@example.com');
    }
  });

  test('un fallo real (red, cuota) sí se informa', async () => {
    await assert.rejects(cargarAuth({ responder: sinRed }).Auth.recuperarContrasena('ana@example.com'), {
      codigo: 'NETWORK',
    });
    await assert.rejects(
      cargarAuth({ responder: () => errorFirebase('RESET_PASSWORD_EXCEED_LIMIT') }).Auth.recuperarContrasena(
        'ana@example.com',
      ),
      { codigo: 'RESET_PASSWORD_EXCEED_LIMIT' },
    );
  });
});

describe('auth: correos en español', () => {
  test('los correos de recuperación y verificación se piden en español', async () => {
    const { Auth, pedidas } = cargarAuth({
      responder: (url) =>
        url.includes('accounts:signUp') ? json({ idToken: 't', refreshToken: 'r', localId: 'u1' }) : json({}),
    });

    await Auth.recuperarContrasena('ana@example.com');
    await Auth.registrar({ nombre: 'Ana', correo: 'ana@example.com', contrasena: 'Segura123!' });

    const correos = pedidas.filter((p) => p.url.includes('accounts:sendOobCode'));
    assert.deepEqual(
      correos.map((p) => [p.cuerpo.requestType, p.cabeceras['X-Firebase-Locale']]),
      [['PASSWORD_RESET', 'es'], ['VERIFY_EMAIL', 'es']],
    );
  });
});

describe('auth: renovación y cierre de sesión', () => {
  test('sin conexión, una sesión vencida no se borra', async () => {
    const { Auth, almacen } = cargarAuth({ responder: sinRed, almacen: sesionVencida() });

    const sesion = await Auth.sesionValida();

    assert.equal(sesion.uid, 'u1');
    assert.ok(almacen[CLAVE], 'la sesión sigue guardada');
  });

  test('un refresh token revocado o vencido sí cierra la sesión', async () => {
    for (const codigo of ['TOKEN_EXPIRED', 'USER_DISABLED', 'INVALID_REFRESH_TOKEN', 'USER_NOT_FOUND']) {
      const { Auth, almacen } = cargarAuth({ responder: () => errorFirebase(codigo), almacen: sesionVencida() });
      assert.equal(await Auth.sesionValida(), null, codigo);
      assert.equal(almacen[CLAVE], undefined, codigo);
    }
  });

  test('renueva y guarda el token nuevo', async () => {
    const { Auth, almacen } = cargarAuth({
      almacen: sesionVencida(),
      responder: () => json({ id_token: 'nuevo', refresh_token: 'refresh-2', expires_in: '3600', user_id: 'u1' }),
    });
    const sesion = await Auth.sesionValida();
    assert.equal(sesion.idToken, 'nuevo');
    assert.equal(JSON.parse(almacen[CLAVE]).refreshToken, 'refresh-2');
  });

  test('con la API, cerrar sesión revoca con un token vigente y borra al instante', async () => {
    const { Auth, pedidas, almacen } = cargarAuth({
      backend: 'https://api.test',
      almacen: sesionVencida(),
      responder: (url) =>
        url.includes('securetoken')
          ? json({ id_token: 'fresco', refresh_token: 'refresh-2', expires_in: '3600', user_id: 'u1' })
          : json({ mensaje: 'Sesión cerrada.' }),
    });

    const cierre = Auth.cerrarSesion();
    assert.equal(almacen[CLAVE], undefined, 'se borra sin esperar a la red');
    await cierre;
    await esperarMicrotareas();

    const revocar = pedidas.find((p) => p.url === 'https://api.test/api/auth/cerrar');
    assert.ok(revocar, 'llama a /cerrar');
    assert.equal(revocar.autorizacion, 'Bearer fresco');
  });
});

describe('auth: «Mantener sesión iniciada»', () => {
  const entrar = (json) => (url) =>
    url.includes('signInWithPassword') ? json({ idToken: 't', refreshToken: 'r', localId: 'u1' }) : json({ users: [] });

  test('sin marcarla, la sesión vive en sessionStorage y no en localStorage', async () => {
    const { Auth, almacen, sesiones } = cargarAuth({ responder: entrar(json) });

    await Auth.iniciarSesion({ correo: 'ana@example.com', contrasena: 'Segura123!' });

    assert.equal(almacen[CLAVE], undefined);
    assert.equal(JSON.parse(sesiones[CLAVE]).uid, 'u1');
    assert.equal(Auth.sesionGuardada().uid, 'u1');
  });

  test('marcada, la sesión va a localStorage (también al registrarse)', async () => {
    const login = cargarAuth({ responder: entrar(json) });
    await login.Auth.iniciarSesion({ correo: 'ana@example.com', contrasena: 'Segura123!', recordar: true });
    assert.equal(JSON.parse(login.almacen[CLAVE]).recordar, true);
    assert.equal(login.sesiones[CLAVE], undefined);

    const registro = cargarAuth({
      responder: (url) =>
        url.includes('accounts:signUp') ? json({ idToken: 't', refreshToken: 'r', localId: 'u2' }) : json({}),
    });
    await registro.Auth.registrar({
      nombre: 'Ana',
      correo: 'ana@example.com',
      contrasena: 'Segura123!',
      recordar: true,
    });
    assert.equal(JSON.parse(registro.almacen[CLAVE]).uid, 'u2');
  });

  test('al renovar, una sesión sin marcar sigue en sessionStorage', async () => {
    const vencida = JSON.parse(sesionVencida()[CLAVE]);
    delete vencida.recordar;
    const { Auth, almacen, sesiones } = cargarAuth({
      sesiones: { [CLAVE]: JSON.stringify(vencida) },
      responder: () => json({ id_token: 'nuevo', refresh_token: 'refresh-2', expires_in: '3600', user_id: 'u1' }),
    });

    await Auth.sesionValida();

    assert.equal(JSON.parse(sesiones[CLAVE]).idToken, 'nuevo');
    assert.equal(almacen[CLAVE], undefined);
  });

  test('una sesión vieja en localStorage sin la marca pasa a sessionStorage', () => {
    const vieja = JSON.parse(sesionVencida()[CLAVE]);
    delete vieja.recordar;
    const { Auth, almacen, sesiones } = cargarAuth({ almacen: { [CLAVE]: JSON.stringify(vieja) } });

    assert.equal(Auth.sesionGuardada().uid, 'u1');
    assert.equal(almacen[CLAVE], undefined, 'ya no queda en localStorage');
    assert.equal(JSON.parse(sesiones[CLAVE]).uid, 'u1');
  });

  test('cerrar sesión borra las dos', async () => {
    const { Auth, almacen, sesiones } = cargarAuth({
      almacen: sesionVencida(),
      sesiones: sesionVencida(),
    });
    await Auth.cerrarSesion();
    assert.equal(almacen[CLAVE], undefined);
    assert.equal(sesiones[CLAVE], undefined);
  });
});

describe('auth: errores de la API con mensaje claro (#109)', () => {
  async function errorDeLogin(respuesta) {
    const { Auth } = cargarAuth({ backend: 'https://api.test', responder: () => respuesta });
    let capturado;
    await Auth.iniciarSesion({ correo: 'ana@example.com', contrasena: 'Segura123!' }).catch((e) => {
      capturado = e;
    });
    return Auth.mapearError(capturado);
  }

  test('el 429 del limitador (sin «codigo») pide esperar un minuto', async () => {
    assert.equal(
      await errorDeLogin(json({ error: 'Demasiadas peticiones. Intenta más tarde.' }, 429)),
      'Demasiados intentos. Espera un minuto e inténtalo de nuevo.',
    );
  });

  test('SIN_CONEXION de la API dice que no se pudo conectar con el servidor', async () => {
    assert.equal(
      await errorDeLogin(json({ error: 'No pudimos conectar.', codigo: 'SIN_CONEXION' }, 503)),
      'No pudimos conectar con el servidor. Revisa tu conexión.',
    );
  });
});
