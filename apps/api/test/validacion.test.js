// apps/api/test/validacion.test.js
// Pruebas de la fuente única de validación compartida con la web.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const V = require('../src/dominio/validacion');

describe('validación compartida', () => {
  test('correo: acepta válidos y rechaza largos, espacios y control', () => {
    assert.equal(V.validarCorreo('persona@example.com'), '');
    assert.match(V.validarCorreo('sin-arroba'), /inválido/);
    assert.match(V.validarCorreo('a@b.c'), /inválido/);
    assert.match(V.validarCorreo('x'.repeat(250) + '@b.co'), /inválido/);
    assert.match(V.validarCorreo('a\u0000@b.co'), /inválido/);
  });

  test('contraseña: exige composición, límites y no contener el correo', () => {
    assert.equal(V.validarContrasena('Segura123!'), '');
    assert.match(V.validarContrasena('corta1!A'), /al menos 10/);
    assert.match(V.validarContrasena('a'.repeat(65) + 'A1!'), /no puede pasar de 64/);
    assert.match(V.validarContrasena('sinmayusculas1!'), /minúsculas y mayúsculas/);
    assert.match(V.validarContrasena('SinNumeros!!'), /número/);
    assert.match(V.validarContrasena('SinSimbolos123'), /símbolo/);
    assert.ok(V.COMUNES.includes('password123'));
    assert.match(
      V.validarContrasena('victor123!A', { correo: 'victor@example.com' }),
      /no debe contener tu correo/,
    );
    // El correo corto no activa la regla para evitar falsos positivos.
    assert.equal(
      V.validarContrasena('ab123456!A', { correo: 'ab@example.com' }),
      '',
    );
  });

  test('nombre: 2–60 y sin caracteres de control', () => {
    assert.equal(V.validarNombre('Ana'), '');
    assert.match(V.validarNombre('A'), /inválido/);
    assert.match(V.validarNombre('x'.repeat(61)), /inválido/);
    assert.match(V.validarNombre('Ana\u0007'), /inválido/);
  });

  test('producto, tienda, descripción y zona respetan sus límites', () => {
    assert.equal(V.validarProducto('Audífonos'), '');
    assert.match(V.validarProducto('x'), /entre 2 y 120/);
    assert.match(V.validarProducto('x'.repeat(121)), /entre 2 y 120/);
    assert.equal(V.validarTienda('Amazon'), '');
    assert.match(V.validarTienda('x'), /entre 2 y 80/);
    assert.equal(V.validarDescripcion('x'.repeat(500)), '');
    assert.match(V.validarDescripcion('x'.repeat(501)), /no puede pasar de 500/);
    assert.equal(V.validarZona('Centro'), '');
    assert.match(V.validarZona(''), /inválida/);
  });

  test('precio: entero seguro positivo y conversión desde pesos', () => {
    assert.equal(V.validarPrecioCentavos(49900), '');
    for (const malo of [0, -1, 1.5, Infinity, NaN, 10000000001, '100']) {
      assert.match(V.validarPrecioCentavos(malo), /entero positivo/);
    }
    assert.equal(V.precioCentavosDesdeInput('499'), 49900);
    assert.equal(V.precioCentavosDesdeInput('499.99'), 49999);
    assert.equal(V.precioCentavosDesdeInput('499.999'), null);
    assert.equal(V.precioCentavosDesdeInput('1e309'), null);
    assert.equal(V.precioCentavosDesdeInput('0'), null);
    assert.equal(V.precioCentavosDesdeInput('Infinity'), null);
  });

  test('moneda: exactamente tres letras', () => {
    assert.equal(V.validarMoneda('MXN'), '');
    assert.match(V.validarMoneda('MX'), /3 letras/);
    assert.match(V.validarMoneda('MX1'), /3 letras/);
  });

  test('recortar y limpiar no exceden el límite', () => {
    assert.equal(V.recortar('  hola   mundo  ', 5), 'hola');
    assert.equal(V.limpiar('  hola   mundo  '), 'hola mundo');
    assert.equal(V.recortar('x'.repeat(200), V.LIMITES.busquedaMax).length, 80);
  });
});

describe('URLs https', () => {
  test('acepta https y rechaza http, javascript, largas y control', () => {
    assert.equal(V.validarUrlHttps('https://tienda.test/oferta'), '');
    assert.match(V.validarUrlHttps('http://tienda.test/oferta'), /https/);
    assert.match(V.validarUrlHttps('javascript:alert(1)'), /https|URL/);
    assert.match(V.validarUrlHttps('no-es-url'), /URL/);
    assert.match(V.validarUrlHttps(''), /URL/);
    assert.match(V.validarUrlHttps(`https://x.test/${'a'.repeat(2100)}`), /URL/);
    assert.match(V.validarUrlHttps('https://x.test/a\u0000b'), /URL/);
  });
});
