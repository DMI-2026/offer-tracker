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

  test('contraseña: mínimo 10, mayúsculas, minúsculas, número y símbolo', () => {
    assert.equal(Auth.validarContrasena('Segura123!'), '');
    assert.match(Auth.validarContrasena('Corta1!'), /al menos 10/);
    assert.match(Auth.validarContrasena('segura123!'), /mayúsculas/);
    assert.match(Auth.validarContrasena('SEGURA123!'), /minúsculas|mayúsculas/);
    assert.match(Auth.validarContrasena('Segura!!!!'), /número/);
    assert.match(Auth.validarContrasena('Segura1234'), /símbolo/);
    assert.match(Auth.validarContrasena('password123'), /común|mayúsculas/);
    assert.match(Auth.validarContrasena('A'.repeat(65) + '1!'), /no puede pasar/);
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
