const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { crearApp } = require('../src/app');
const { origenesPermitidos, validarEntorno } = require('../src/seguridad');
const { middlewareVerificarToken } = require('../src/servicios/autenticacionServicio');

describe('seguridad HTTP', () => {
  let servidor;
  let base;

  before(async () => {
    // Proveedor explícito: con NODE_ENV=production y sin ofertas.json la
    // búsqueda respondería 503 SIN_DATOS y no se probaría el límite (#52).
    const app = crearApp({
      limites: { global: 100, productos: 1, alertas: 1 },
      opcionesProveedor: { formato: 'generico', url: '', produccion: false },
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

  test('cabeceras de seguridad y sin x-powered-by', async () => {
    const res = await fetch(`${base}/api/salud`);
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('x-powered-by'), null);
    assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
    assert.equal(res.headers.get('x-frame-options'), 'DENY');
    assert.match(res.headers.get('content-security-policy') || '', /default-src 'none'/);
  });

  test('CORS solo devuelve el origen permitido', async () => {
    const ok = await fetch(`${base}/api/salud`, {
      headers: { Origin: 'https://dmi-2026.github.io' },
    });
    assert.equal(ok.headers.get('access-control-allow-origin'), 'https://dmi-2026.github.io');
    const mal = await fetch(`${base}/api/salud`, {
      headers: { Origin: 'https://sitio-malicioso.example' },
    });
    assert.equal(mal.headers.get('access-control-allow-origin'), null);
  });

  test('un token sin configuración de Firebase responde 500, no 401', async () => {
    const anterior = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    delete process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    const app = crearApp({ limites: { global: 100, productos: 1, alertas: 100 } });
    const s = await new Promise((resolve) => {
      const servidorPrueba = app.listen(0, () => resolve(servidorPrueba));
    });
    const puerto = s.address().port;
    const res = await fetch(`http://127.0.0.1:${puerto}/api/alertas`, {
      headers: { Authorization: 'Bearer token' },
    });
    assert.equal(res.status, 500);
    await new Promise((resolve) => s.close(resolve));
    if (anterior !== undefined) process.env.FIREBASE_SERVICE_ACCOUNT_JSON = anterior;
  });

  test('404 en JSON y rate limit 429', async () => {
    const perdida = await fetch(`${base}/api/no-existe`);
    assert.equal(perdida.status, 404);
    assert.equal((await perdida.json()).error, 'Ruta no encontrada.');

    const primera = await fetch(`${base}/api/productos?q=audifonos`);
    assert.equal(primera.status, 200);
    const segunda = await fetch(`${base}/api/productos?q=audifonos`);
    assert.equal(segunda.status, 429);
    assert.ok(segunda.headers.get('retry-after'));
  });
});

describe('configuración de producción', () => {
  test('en producción no se aceptan orígenes localhost', () => {
    const produccion = origenesPermitidos({ NODE_ENV: 'production', CORS_ORIGINS: 'https://extra.test' });
    assert.deepEqual([...produccion].sort(), ['https://dmi-2026.github.io', 'https://extra.test']);

    const desarrollo = origenesPermitidos({ NODE_ENV: 'development', CORS_ORIGINS: '' });
    assert.ok(desarrollo.has('http://localhost:8092'));
    assert.ok(desarrollo.has('https://dmi-2026.github.io'));
  });

  test('en producción TRUST_PROXY debe declararse de forma explícita', () => {
    assert.throws(() => validarEntorno({ NODE_ENV: 'production' }), /TRUST_PROXY/);
    assert.throws(() => validarEntorno({ NODE_ENV: 'production', TRUST_PROXY: '' }), /TRUST_PROXY/);
    assert.throws(() => validarEntorno({ NODE_ENV: 'production', TRUST_PROXY: 'si' }), /TRUST_PROXY/);
    assert.doesNotThrow(() => validarEntorno({ NODE_ENV: 'production', TRUST_PROXY: '1' }));
    assert.doesNotThrow(() => validarEntorno({ NODE_ENV: 'production', TRUST_PROXY: '0' }));
    assert.doesNotThrow(() => validarEntorno({}));
  });
});

describe('verificación de token: 401 frente a 503', () => {
  async function estadoCon(error) {
    const middleware = middlewareVerificarToken({
      verificarToken: async () => { throw error; },
    });
    let estado = 0;
    let cuerpo = null;
    const res = {
      status(codigo) { estado = codigo; return this; },
      json(datos) { cuerpo = datos; return this; },
    };
    await middleware({ get: () => 'Bearer x' }, res, () => { estado = 200; });
    return { estado, cuerpo };
  }

  test('token revocado, expirado o inválido responde 401', async () => {
    for (const code of ['auth/id-token-revoked', 'auth/id-token-expired', 'auth/argument-error']) {
      const error = Object.assign(new Error('x'), { code });
      assert.equal((await estadoCon(error)).estado, 401, code);
    }
    assert.equal((await estadoCon(new Error('sin código'))).estado, 401);
  });

  test('una caída de red al verificar responde 503 y no cierra la sesión', async () => {
    for (const code of ['app/network-error', 'app/network-timeout', 'auth/internal-error']) {
      const error = Object.assign(new Error('x'), { code });
      const { estado, cuerpo } = await estadoCon(error);
      assert.equal(estado, 503, code);
      assert.deepEqual(cuerpo, { error: 'Servicio de autenticación no disponible.' });
    }
  });
});
