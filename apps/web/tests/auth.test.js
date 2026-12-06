const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const Auth = require('../js/auth.js');

describe('auth: validaciones del cliente', () => {
  test('correo válido e inválido', () => {
    assert.equal(Auth.validarCorreo('kuki@example.com'), '');
    assert.equal(Auth.validarCorreo('sin-arroba'), 'Correo inválido.');
    assert.equal(Auth.validarCorreo(''), 'Correo inválido.');
    assert.equal(Auth.validarCorreo('a@b'), 'Correo inválido.');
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
    assert.equal(Auth.validarNombre('A'), 'Nombre inválido.');
    assert.equal(Auth.validarNombre('x'.repeat(61)), 'Nombre inválido.');
  });

  test('los errores de Firebase se traducen sin filtrar detalles', () => {
    assert.match(Auth.mapearError({ codigo: 'EMAIL_EXISTS' }), /ya está registrado/);
    assert.match(Auth.mapearError({ codigo: 'INVALID_LOGIN_CREDENTIALS' }), /Correo o contraseña/);
    assert.match(Auth.mapearError({ codigo: 'TOO_MANY_ATTEMPTS_TRY_LATER' }), /Demasiados intentos/);
    assert.match(Auth.mapearError({ codigo: 'API_KEY_HTTP_REFERRER_BLOCKED' }), /dominio/);
    assert.match(Auth.mapearError({ codigo: 'DESCONOCIDO' }), /No pudimos completar/);
  });

  test('el login no revela si la cuenta existe o está deshabilitada', () => {
    const generico = Auth.mapearError({ codigo: 'INVALID_LOGIN_CREDENTIALS' });
    assert.equal(generico, 'Correo o contraseña incorrectos.');
    assert.equal(Auth.mapearError({ codigo: 'EMAIL_NOT_FOUND' }), generico);
    assert.equal(Auth.mapearError({ codigo: 'INVALID_PASSWORD' }), generico);
    assert.equal(Auth.mapearError({ codigo: 'USER_DISABLED' }), generico);
  });

  test('el mensaje de la política de Firebase coincide con el mínimo real', () => {
    const mensaje = Auth.mapearError({ codigo: 'PASSWORD_DOES_NOT_MEET_REQUIREMENTS' });
    assert.match(mensaje, new RegExp('al menos ' + Auth.MIN + ' caracteres'));
    assert.doesNotMatch(mensaje, /8/);
  });

  test('sin ventana no se reporta configuración', () => {
    assert.equal(Auth.configurada(), false);
  });
});
