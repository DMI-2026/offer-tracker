// apps/web/tests/accion.test.js
// Página de acciones de cuenta (accion.html + js/accion.js): restablecer la
// contraseña, verificar el correo y recuperar el correo. Fetch falso; no se
// llama a Firebase.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Accion = require('../js/accion.js');

const json = (datos, status = 200) => ({ ok: status < 400, status, json: async () => datos });
const falla = (mensaje) => json({ error: { message: mensaje } }, 400);

function crear(responder = () => json({}), apiKey = 'llave') {
  const pedidas = [];
  const accion = Accion.crearAccion({
    apiKey,
    fetch: async (url, opciones) => {
      pedidas.push({ url, cuerpo: JSON.parse(opciones.body), cabeceras: opciones.headers });
      return responder(url);
    },
  });
  return { accion, pedidas };
}

const RESET = { modo: 'resetPassword', codigo: 'codigo-1' };

describe('accion: parámetros del enlace', () => {
  test('lee mode y oobCode e ignora lo demás', () => {
    assert.deepEqual(
      { ...Accion.leerParametros('?mode=resetPassword&oobCode=abc&apiKey=x&lang=en') },
      { modo: 'resetPassword', codigo: 'abc' },
    );
    assert.deepEqual({ ...Accion.leerParametros('') }, { modo: '', codigo: '' });
  });

  test('un modo desconocido o sin código no llama a Firebase', async () => {
    for (const params of [{ modo: 'otro', codigo: 'x' }, { modo: 'resetPassword', codigo: '' }]) {
      const { accion, pedidas } = crear();
      const vista = await accion.preparar(params);
      assert.equal(vista.vista, 'error');
      assert.match(vista.texto, /incompleto/);
      assert.equal(pedidas.length, 0);
    }
  });
});

describe('accion: restablecer contraseña', () => {
  test('comprueba el código, muestra el correo y pide en español', async () => {
    const { accion, pedidas } = crear(() => json({ email: 'ana@example.com', requestType: 'PASSWORD_RESET' }));

    const vista = await accion.preparar(RESET);

    assert.deepEqual({ ...vista }, { vista: 'contrasena', correo: 'ana@example.com' });
    assert.match(pedidas[0].url, /accounts:resetPassword\?key=llave$/);
    assert.deepEqual(pedidas[0].cuerpo, { oobCode: 'codigo-1' }, 'sin newPassword solo comprueba');
    assert.equal(pedidas[0].cabeceras['X-Firebase-Locale'], 'es');
  });

  test('un enlace vencido o usado lo explica', async () => {
    for (const codigo of ['EXPIRED_OOB_CODE', 'INVALID_OOB_CODE : detalle']) {
      const { accion } = crear(() => falla(codigo));
      const vista = await accion.preparar(RESET);
      assert.equal(vista.vista, 'error', codigo);
      assert.match(vista.texto, /venció o ya se usó.*Olvidaste/, codigo);
    }
  });

  test('aplica la política de la app antes de llamar a Firebase', async () => {
    const casos = [
      ['abcdef', 'abcdef', /al menos 10/],
      ['segura123!', 'segura123!', /mayúsculas/],
      ['Anagarcia1!', 'Anagarcia1!', /no debe contener tu correo/],
      ['Segura123!', 'Segura123?', /no coinciden/],
    ];
    for (const [nueva, repetida, esperado] of casos) {
      const { accion, pedidas } = crear();
      const vista = await accion.guardarContrasena(RESET, 'anagarcia@example.com', nueva, repetida);
      assert.equal(vista.vista, 'contrasena', nueva);
      assert.match(vista.aviso, esperado, nueva);
      assert.equal(vista.correo, 'anagarcia@example.com');
      assert.equal(pedidas.length, 0, nueva);
    }
  });

  test('con una contraseña válida la guarda y confirma', async () => {
    const { accion, pedidas } = crear(() => json({ email: 'ana@example.com' }));

    const vista = await accion.guardarContrasena(RESET, 'ana@example.com', 'Segura123!', 'Segura123!');

    assert.equal(vista.vista, 'listo');
    assert.equal(vista.titulo, 'Contraseña actualizada');
    assert.deepEqual(pedidas[0].cuerpo, { oobCode: 'codigo-1', newPassword: 'Segura123!' });
  });

  test('si Firebase rechaza la contraseña, sigue en el formulario con el motivo', async () => {
    const { accion } = crear(() => falla('PASSWORD_DOES_NOT_MEET_REQUIREMENTS : Missing [x]'));
    const vista = await accion.guardarContrasena(RESET, 'ana@example.com', 'Segura123!', 'Segura123!');
    assert.equal(vista.vista, 'contrasena');
    assert.match(vista.aviso, /al menos 10 caracteres/);
  });

  test('sin red o sin configuración lo dice', async () => {
    const sinRed = crear(() => {
      throw new TypeError('Failed to fetch');
    });
    assert.match(
      (await sinRed.accion.guardarContrasena(RESET, 'a@example.com', 'Segura123!', 'Segura123!')).texto,
      /Revisa tu conexión/,
    );
    assert.match((await crear(() => json({}), '').accion.preparar(RESET)).texto, /no está configurado/);
  });
});

describe('accion: verificar y recuperar correo', () => {
  test('verifyEmail aplica el código y confirma', async () => {
    const { accion, pedidas } = crear(() => json({ emailVerified: true }));
    const vista = await accion.preparar({ modo: 'verifyEmail', codigo: 'v1' });
    assert.equal(vista.vista, 'listo');
    assert.equal(vista.titulo, 'Correo verificado');
    assert.match(pedidas[0].url, /accounts:update/);
    assert.deepEqual(pedidas[0].cuerpo, { oobCode: 'v1' });
  });

  test('un enlace de verificación vencido manda a pedir otro desde el perfil', async () => {
    const { accion } = crear(() => falla('EXPIRED_OOB_CODE'));
    const vista = await accion.preparar({ modo: 'verifyEmail', codigo: 'v1' });
    assert.match(vista.texto, /desde tu perfil/);
  });

  test('recoverEmail dice qué correo volvió y sugiere cambiar la contraseña', async () => {
    const { accion } = crear(() => json({ email: 'ana@example.com' }));
    const vista = await accion.preparar({ modo: 'recoverEmail', codigo: 'r1' });
    assert.equal(vista.titulo, 'Recuperamos tu correo');
    assert.match(vista.texto, /ana@example\.com.*restablece tu contraseña/);
  });
});

describe('accion.html', () => {
  const html = fs.readFileSync(path.join(__dirname, '..', 'accion.html'), 'utf8');
  const fuente = fs.readFileSync(path.join(__dirname, '..', 'js', 'accion.js'), 'utf8');

  test('tiene cada elemento que usa el script', () => {
    const usados = [...fuente.matchAll(/\$\('([a-z-]+)'\)/g)].map((m) => m[1]);
    const faltan = [...new Set(usados)].filter((id) => !html.includes(`id="${id}"`));
    assert.deepEqual(faltan, []);
  });

  test('carga config y validación antes del script, sin scripts en línea', () => {
    const scripts = [...html.matchAll(/<script src="([^"]+)"><\/script>/g)].map((m) => m[1]);
    assert.deepEqual(scripts, ['js/config.js', 'js/dominio/validacion.js', 'js/accion.js']);
    assert.doesNotMatch(html, /<script>(?!<)/);
  });

  test('el despliegue de Pages publica cada página HTML de la web', () => {
    const flujo = fs.readFileSync(path.join(__dirname, '..', '..', '..', '.github', 'workflows', 'pages-dev.yml'), 'utf8');
    const paginas = fs.readdirSync(path.join(__dirname, '..')).filter((f) => f.endsWith('.html'));
    assert.ok(paginas.includes('accion.html'));
    assert.deepEqual(paginas.filter((p) => !flujo.includes(`apps/web/${p}`)), []);
  });

  test('no filtra el código del enlace: sin referrer y solo habla con Firebase Auth', () => {
    assert.match(html, /<meta name="referrer" content="no-referrer">/);
    assert.match(html, /connect-src https:\/\/identitytoolkit\.googleapis\.com;/);
    assert.doesNotMatch(html, /unsafe-inline/);
    assert.match(html, /<html lang="es">/);
  });
});
