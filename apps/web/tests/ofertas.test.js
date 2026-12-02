const test = require('node:test');
const assert = require('node:assert');

const CazaOfertas = require('../js/ofertas.js');
const CazaUtil = require('../js/util.js');

const OFERTAS = [
  { id: '1', titulo: 'Audífonos Bluetooth', tienda: 'Amazon', precioCentavos: 69900, categoria: 'Audio' },
  { id: '2', titulo: 'Silla gamer', tienda: 'Mercado Libre', precioCentavos: 259900, categoria: 'Hogar' },
];

test('filtra por texto sin acentos ni mayúsculas', () => {
  const resultado = CazaOfertas.filtrar(OFERTAS, 'AUDIFONOS');
  assert.equal(resultado.length, 1);
  assert.equal(resultado[0].id, '1');
});

test('filtra por tienda', () => {
  const resultado = CazaOfertas.filtrar(OFERTAS, '', 'mercado libre');
  assert.equal(resultado.length, 1);
  assert.equal(resultado[0].id, '2');
});

test('sin consulta devuelve todas', () => {
  assert.equal(CazaOfertas.filtrar(OFERTAS, '').length, 2);
});

test('lista vacía o inválida no rompe', () => {
  assert.deepEqual(CazaOfertas.filtrar(null, 'x'), []);
});

test('minutosDesde calcula la diferencia', () => {
  const ahora = new Date('2026-12-02T12:00:00.000Z');
  assert.equal(CazaOfertas.minutosDesde('2026-12-02T11:30:00.000Z', ahora), 30);
  assert.equal(CazaOfertas.minutosDesde('no-es-fecha', ahora), null);
});

test('imagenProxy codifica la url original', () => {
  const proxied = CazaOfertas.imagenProxy('https://ejemplo.com/a b.jpg', 240);
  assert.match(proxied, /^https:\/\/images\.weserv\.nl\/\?url=/);
  assert.match(proxied, /a%20b\.jpg/);
  assert.match(proxied, /w=240/);
  assert.equal(CazaOfertas.imagenProxy(''), '');
});

test('precioACentavos entiende formatos mexicanos', async () => {
  const { precioACentavos } = await import('../../../scripts/actualizar-ofertas.mjs');
  assert.equal(precioACentavos('$1,319'), 131900);
  assert.equal(precioACentavos('$97'), 9700);
  assert.equal(precioACentavos('$1,319.50'), 131950);
  assert.equal(precioACentavos('$12.50'), 1250);
  assert.equal(precioACentavos(''), null);
});

test('precioAnterior detecta "antes $X" y porcentajes', async () => {
  const { precioAnterior } = await import('../../../scripts/actualizar-ofertas.mjs');
  assert.equal(precioAnterior('Hogwarts Legacy $99.90 (antes $999) -90%', 9990), 99900);
  assert.equal(precioAnterior('Audífonos con 25% de descuento', 75000), 100000);
  assert.equal(precioAnterior('Sin pistas de precio', 50000), null);
});

test('parsearFeed mapea los ítems del RSS', async () => {
  const { parsearFeed } = await import('../../../scripts/actualizar-ofertas.mjs');
  const xml = `<rss><channel>
    <item>
      <category><![CDATA[Audio]]></category>
      <pepper:merchant name="Amazon" price="$1,319"/>
      <media:content medium="image" url="https://img.test/a.jpg"/>
      <title><![CDATA[Audífonos con descuento]]></title>
      <link>https://www.promodescuentos.com/ofertas/audifonos-123</link>
      <pubDate>Wed, 02 Dec 2026 16:32:28 -0600</pubDate>
    </item>
    <item><title><![CDATA[Sin tienda]]></title><link>https://x.test/1</link></item>
  </channel></rss>`;
  const ofertas = parsearFeed(xml);
  assert.equal(ofertas.length, 1);
  assert.equal(ofertas[0].tienda, 'Amazon');
  assert.equal(ofertas[0].precioCentavos, 131900);
  assert.equal(ofertas[0].imagen, 'https://img.test/a.jpg');
  assert.equal(ofertas[0].categoria, 'Audio');
});

test('util.pesos sigue formateando en pesos', () => {
  assert.equal(CazaUtil.pesos(131900), '$1,319');
});
