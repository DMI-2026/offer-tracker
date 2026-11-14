// Pruebas del catálogo de ejemplo: esquema de productos y ofertas.
const test = require('node:test');
const assert = require('node:assert');
const { PRODUCTOS, TIENDAS, CATEGORIAS } = require('../js/datos.js');

const CAMPOS_PRODUCTO = ['id', 'nombre', 'marca', 'categoria', 'desc', 'ofertas'];
const CAMPOS_OFERTA = ['t', 'precio', 'envio', 'hace'];

test('el catálogo es un arreglo con productos', () => {
  assert.ok(Array.isArray(PRODUCTOS), 'PRODUCTOS debe ser un arreglo');
  assert.ok(PRODUCTOS.length > 0, 'PRODUCTOS no debe estar vacío');
});

test('cada producto declara los campos obligatorios', () => {
  for (const producto of PRODUCTOS) {
    for (const campo of CAMPOS_PRODUCTO) {
      assert.ok(
        Object.prototype.hasOwnProperty.call(producto, campo),
        `${producto.id || '(sin id)'} no tiene el campo ${campo}`
      );
    }
  }
});

test('los textos del producto son cadenas no vacías', () => {
  for (const producto of PRODUCTOS) {
    for (const campo of ['id', 'nombre', 'marca', 'categoria', 'desc']) {
      const valor = producto[campo];
      assert.strictEqual(typeof valor, 'string', `${producto.id}: ${campo} no es texto`);
      assert.ok(valor.trim().length > 0, `${producto.id}: ${campo} está vacío`);
    }
  }
});

test('cada oferta declara los campos obligatorios', () => {
  for (const producto of PRODUCTOS) {
    assert.ok(Array.isArray(producto.ofertas), `${producto.id}: ofertas no es un arreglo`);
    for (const oferta of producto.ofertas) {
      for (const campo of CAMPOS_OFERTA) {
        assert.ok(
          Object.prototype.hasOwnProperty.call(oferta, campo),
          `${producto.id}: una oferta no tiene el campo ${campo}`
        );
      }
    }
  }
});

test('los identificadores de producto no se repiten', () => {
  const ids = PRODUCTOS.map((producto) => producto.id);
  assert.strictEqual(new Set(ids).size, ids.length, 'hay ids de producto repetidos');
});

test('los precios son enteros positivos en centavos', () => {
  for (const producto of PRODUCTOS) {
    for (const oferta of producto.ofertas) {
      assert.ok(
        Number.isInteger(oferta.precio),
        `${producto.id} (${oferta.t}): el precio no es un entero de centavos`
      );
      assert.ok(
        oferta.precio > 0,
        `${producto.id} (${oferta.t}): el precio debe ser mayor que cero`
      );
    }
  }
});

test('el envío es un entero no negativo', () => {
  for (const producto of PRODUCTOS) {
    for (const oferta of producto.ofertas) {
      assert.ok(
        Number.isInteger(oferta.envio),
        `${producto.id} (${oferta.t}): el envío no es un entero de centavos`
      );
      assert.ok(oferta.envio >= 0, `${producto.id} (${oferta.t}): el envío es negativo`);
    }
  }
});

test('cada producto usa una categoría y una tienda conocidas', () => {
  for (const producto of PRODUCTOS) {
    assert.ok(
      CATEGORIAS.includes(producto.categoria),
      `${producto.id}: categoría desconocida (${producto.categoria})`
    );
    for (const oferta of producto.ofertas) {
      assert.ok(TIENDAS[oferta.t], `${producto.id}: tienda desconocida (${oferta.t})`);
    }
  }
});

test('cada producto tiene al menos 3 ofertas para comparar', () => {
  for (const producto of PRODUCTOS) {
    assert.ok(
      producto.ofertas.length >= 3,
      `${producto.id}: solo tiene ${producto.ofertas.length} oferta(s), se esperaban al menos 3`
    );
  }
});

test('cada producto se puede comparar entre al menos 3 tiendas distintas', () => {
  for (const producto of PRODUCTOS) {
    const tiendas = new Set(producto.ofertas.map((oferta) => oferta.t));
    assert.ok(
      tiendas.size >= 3,
      `${producto.id}: solo compite en ${tiendas.size} tienda(s) distinta(s)`
    );
  }
});
