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

test('mapearItem rechaza enlaces no https y fechas inválidas no rompen', async () => {
  const { mapearItem } = await import('../../../scripts/actualizar-ofertas.mjs');
  const base = `<item><category>Audio</category>
    <pepper:merchant name="Amazon" price="$1,319"/>
    <title><![CDATA[Producto]]></title>
    <link>LINK</link>
    <pubDate>NO-ES-FECHA</pubDate></item>`;
  assert.equal(mapearItem(base.replace('LINK', 'http://x.test/a'), 0), null);
  const valido = mapearItem(base.replace('LINK', 'https://x.test/a'), 0);
  assert.ok(valido);
  assert.equal(valido.fecha, null);
});

test('solo se aceptan URLs https', () => {
  assert.equal(CazaOfertas.esHttps('https://tienda.test/a'), true);
  assert.equal(CazaOfertas.esHttps('http://tienda.test/a'), false);
  assert.equal(CazaOfertas.esHttps('javascript:alert(1)'), false);
  assert.equal(CazaOfertas.esHttps('no-es-url'), false);
});

test('util.pesos sigue formateando en pesos', () => {
  assert.equal(CazaUtil.pesos(131900), '$1,319');
});

test('imagenProxy ignora URLs que no son https', () => {
  assert.equal(CazaOfertas.imagenProxy('http://x.test/a.jpg'), '');
  assert.equal(CazaOfertas.imagenProxy('javascript:alert(1)'), '');
  assert.equal(CazaOfertas.imagenProxy(''), '');
  assert.equal(CazaOfertas.imagenProxy(null), '');
});

test('validarItemFeed exige título, tienda, precio entero y enlace https', () => {
  const base = {
    titulo: 'Audífonos Bluetooth',
    tienda: 'Amazon',
    precioCentavos: 49900,
    enlace: 'https://x.test/a',
  };
  assert.equal(CazaOfertas.validarItemFeed(base), true);
  assert.equal(CazaOfertas.validarItemFeed({ ...base, titulo: '' }), false);
  assert.equal(CazaOfertas.validarItemFeed({ ...base, tienda: '' }), false);
  assert.equal(CazaOfertas.validarItemFeed({ ...base, precioCentavos: 0 }), false);
  // $12.30 se representa como 1230 centavos y sí es válido.
  assert.equal(CazaOfertas.validarItemFeed({ ...base, precioCentavos: 1230 }), true);
  // 12.3 serían centavos fraccionarios: contrato M-01 roto.
  assert.equal(CazaOfertas.validarItemFeed({ ...base, precioCentavos: 12.3 }), false);
  assert.equal(CazaOfertas.validarItemFeed({ ...base, precioCentavos: 45.5 }), false);
  assert.equal(CazaOfertas.validarItemFeed({ ...base, enlace: 'http://x.test/a' }), false);
  assert.equal(CazaOfertas.validarItemFeed({ ...base, imagen: 'http://x.test/a.jpg' }), false);
  assert.equal(CazaOfertas.validarItemFeed(null), false);
});

test('cargar descarta ítems inválidos del feed', async () => {
  const valido = {
    id: '1',
    titulo: 'Audífonos Bluetooth',
    tienda: 'Amazon',
    precioCentavos: 49900,
    enlace: 'https://x.test/a',
  };
  const paquete = {
    ofertas: [valido, { ...valido, id: '2', enlace: 'http://x.test/b' }, { id: '3' }],
  };
  const datos = await CazaOfertas.cargar({
    fetchFn: async () => ({ ok: true, json: async () => paquete }),
  });
  assert.equal(datos.ofertas.length, 1);
  assert.equal(datos.ofertas[0].id, '1');
});
