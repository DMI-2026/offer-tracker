// Casos de búsqueda sobre el catálogo: acentos, marca y categoría.
const test = require('node:test');
const assert = require('node:assert');
const { filtrar } = require('../js/filtros.js');
const { PRODUCTOS } = require('../js/datos.js');

const ids = (lista) => lista.map((producto) => producto.id);

test('encuentra el producto sin acentos ni mayúsculas', () => {
  const resultados = filtrar(PRODUCTOS, { consulta: 'audifonos' });
  assert.ok(ids(resultados).includes('p01'), 'la búsqueda plana debe encontrar p01');
});

test('la misma consulta con acentos y mayúsculas da el mismo resultado', () => {
  const plana = filtrar(PRODUCTOS, { consulta: 'audifonos' });
  const acentuada = filtrar(PRODUCTOS, { consulta: 'AUDÍFONOS' });
  assert.deepStrictEqual(ids(acentuada), ids(plana));
});

test('ignora los espacios al inicio y al final de la consulta', () => {
  const limpia = filtrar(PRODUCTOS, { consulta: 'laptop' });
  const conEspacios = filtrar(PRODUCTOS, { consulta: '   laptop   ' });
  assert.deepStrictEqual(ids(conEspacios), ids(limpia));
  assert.ok(ids(limpia).includes('p02'));
});

test('una consulta parcial encuentra el producto', () => {
  const resultados = filtrar(PRODUCTOS, { consulta: 'lap' });
  assert.ok(ids(resultados).includes('p02'), 'lap debe encontrar la laptop');
});

test('busca por marca', () => {
  const resultados = filtrar(PRODUCTOS, { consulta: 'lenovo' });
  assert.ok(resultados.length > 0, 'debe haber al menos un producto Lenovo');
  for (const producto of resultados) {
    assert.match(
      `${producto.nombre} ${producto.marca}`.toLowerCase(),
      /lenovo/,
      `${producto.id} apareció en la búsqueda de marca pero no la menciona`
    );
  }
});

test('busca por categoría', () => {
  const resultados = filtrar(PRODUCTOS, { consulta: 'tecnologia' });
  assert.ok(resultados.length > 0);
  for (const producto of resultados) {
    assert.strictEqual(producto.categoria, 'Tecnología', `${producto.id} no es de tecnología`);
  }
});

test('una consulta sin coincidencias devuelve lista vacía', () => {
  const resultados = filtrar(PRODUCTOS, { consulta: 'zzz' });
  assert.strictEqual(resultados.length, 0);
});

test('la búsqueda no modifica el catálogo original', () => {
  const antes = PRODUCTOS.length;
  filtrar(PRODUCTOS, { consulta: 'audio' });
  assert.strictEqual(PRODUCTOS.length, antes);
});
