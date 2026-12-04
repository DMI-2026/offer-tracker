const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const Auth = require('../js/auth.js');

describe('auth: validaciones del cliente', () => {
  test('correo válido e inválido', () => {
    assert.equal(Auth.validarCorreo('kuki@example.com'), '');
    assert.notEqual(Auth.validarCorreo('sin-arroba'), '');
    assert.notEqual(Auth.validarCorreo(''), '');
    assert.notEqual(Auth.validarCorreo('a@b'), '');
  });

  test('contraseña: mínimo 8, letras y números', () => {
    assert.equal(Auth.validarContrasena('segura123'), '');
    assert.match(Auth.validarContrasena('corta1'), /al menos 8/);
    assert.match(Auth.validarContrasena('sololetras'), /letras y números/);
    assert.match(Auth.validarContrasena('12345678'), /letras y números/);
    assert.match(Auth.validarContrasena('a'.repeat(65) + '1'), /no puede pasar/);
  });

  test('nombre mínimo y máximo', () => {
    assert.equal(Auth.validarNombre('Ana'), '');
    assert.notEqual(Auth.validarNombre('A'), '');
    assert.notEqual(Auth.validarNombre('x'.repeat(61)), '');
  });

  test('los errores de Firebase se traducen sin filtrar detalles', () => {
    assert.match(Auth.mapearError({ codigo: 'EMAIL_EXISTS' }), /ya está registrado/);
    assert.match(Auth.mapearError({ codigo: 'INVALID_LOGIN_CREDENTIALS' }), /Correo o contraseña/);
    assert.match(Auth.mapearError({ codigo: 'TOO_MANY_ATTEMPTS_TRY_LATER' }), /Demasiados intentos/);
    assert.match(Auth.mapearError({ codigo: 'API_KEY_HTTP_REFERRER_BLOCKED' }), /dominio/);
    assert.match(Auth.mapearError({ codigo: 'DESCONOCIDO' }), /No pudimos completar/);
  });

  test('sin ventana no se reporta configuración', () => {
    assert.equal(Auth.configurada(), false);
  });
});
