// apps/web/tests/api.test.js
// #52: cliente de la API (js/api.js) en un contexto aislado, con las tiendas
// y los datos reales y un fetch falso.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const leer = (relativo) => fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');

/** Carga api.js como en el navegador; devuelve el contexto y las peticiones. */
function cargarApi({ url = 'https://api.cazaofertas.test/', responder, imagenes = false } = {}) {
  const pedidas = [];
  const contexto = {
    URL,
    AbortSignal,
    Date,
    CAZA_API_URL: url,
    CAZA_MOSTRAR_IMAGENES_FEED: imagenes,
    CazaOfertas: { esHttps: (v) => typeof v === 'string' && v.startsWith('https://') },
    async fetch(destino, opciones) {
      pedidas.push({ destino, opciones });
      return responder(destino);
    },
  };
  contexto.globalThis = contexto;
  vm.createContext(contexto);
  vm.runInContext(leer('js/dominio/tiendas.js'), contexto);
  vm.runInContext(leer('js/datos.js'), contexto);
  vm.runInContext(leer('js/api.js'), contexto);
  return { contexto, pedidas };
}

const json = (datos, status = 200) => ({ ok: status < 400, status, json: async () => datos });

/** Copia al reino principal para comparar con deepEqual. */
const copia = (valor) => JSON.parse(JSON.stringify(valor));

describe('#52: cliente de la API web', () => {
  test('sin URL configurada no expone CazaApi (la web usa el JSON)', () => {
    const { contexto } = cargarApi({ url: '', responder: () => json({}) });
    assert.equal(contexto.CazaApi, undefined);
  });

  test('busca con la consulta, sin barra final duplicada y con tiempo límite', async () => {
    const { contexto, pedidas } = cargarApi({ responder: () => json({ ofertas: [] }) });

    assert.equal(contexto.CazaApi.BASE, 'https://api.cazaofertas.test');
    const resultado = await contexto.CazaApi.buscar('audífonos sony', []);

    assert.equal(pedidas.length, 1);
    assert.equal(
      pedidas[0].destino,
      'https://api.cazaofertas.test/api/productos?q=aud%C3%ADfonos+sony',
    );
    assert.ok(pedidas[0].opciones.signal instanceof AbortSignal);
    assert.deepEqual(copia(resultado), { productos: [], fuente: 'api', aviso: null });
  });

  test('agrupa las ofertas por producto y completa con el catálogo local', async () => {
    const ahora = Date.now();
    const { contexto } = cargarApi({
      responder: () =>
        json({
          fuente: 'proveedor',
          aviso: 'datos de prueba',
          ofertas: [
            {
              id: 'p1',
              nombre: 'Audífonos Sony ',
              tienda: 'Amazon',
              precioCentavos: 99900,
              actualizadoEn: new Date(ahora - 10 * 60000).toISOString(),
              img: 'https://cdn.test/a.jpg',
            },
            {
              nombre: 'audífonos sony',
              tienda: 'Cyberpuerta',
              precioCentavos: '105000',
              actualizadoEn: 'no es fecha',
            },
            { nombre: '   ', tienda: 'Amazon', precioCentavos: 1 },
            null,
            { nombre: 42 },
          ],
        }),
    });
    const catalogo = [
      { nombre: 'Audífonos Sony', marca: 'Sony', categoria: 'Audio', img: '', desc: 'Inalámbricos' },
    ];

    const resultado = await contexto.CazaApi.buscar('sony', catalogo);

    assert.equal(resultado.fuente, 'proveedor');
    assert.equal(resultado.aviso, 'datos de prueba');
    assert.deepEqual(copia(resultado.productos), [
      {
        id: 'p1',
        nombre: 'Audífonos Sony',
        marca: 'Sony',
        categoria: 'Audio',
        // Sin CAZA_MOSTRAR_IMAGENES_FEED = true la imagen del feed no se usa.
        img: '',
        desc: 'Inalámbricos',
        ofertas: [
          { t: 'amazon', precio: 99900, envio: 0, sinEnvio: true, hace: 10 },
          { t: 'tienda-cyberpuerta', precio: 105000, envio: 0, sinEnvio: true, hace: 0 },
        ],
      },
    ]);
    // La tienda nueva queda registrada con su nombre visible.
    assert.equal(contexto.CazaDatos.TIENDAS['tienda-cyberpuerta'].nombre, 'Cyberpuerta');
  });

  test('un producto que no está en el catálogo se marca como de la API', async () => {
    const { contexto } = cargarApi({
      imagenes: true,
      responder: () =>
        json({
          ofertas: [
            { nombre: 'Monitor 27 QHD', tienda: 'DDTech', precioCentavos: 459900, img: 'https://cdn.test/m.jpg' },
            { nombre: 'Mouse', tienda: 'DDTech', precioCentavos: 19900, img: 'http://inseguro.test/m.jpg' },
          ],
        }),
    });

    const [monitor, mouse] = (await contexto.CazaApi.buscar('monitor', [])).productos;

    assert.equal(monitor.id, 'api-monitor-27-qhd');
    assert.equal(monitor.marca, 'API');
    assert.equal(monitor.categoria, 'Otros');
    assert.equal(monitor.desc, 'Oferta obtenida de la API.');
    assert.equal(monitor.img, 'https://cdn.test/m.jpg');
    // Con imágenes activadas, una URL que no es https se descarta.
    assert.equal(mouse.img, '');
  });

  test('si la API responde con error lanza «API no disponible»', async () => {
    const { contexto } = cargarApi({ responder: () => json({}, 503) });
    await assert.rejects(contexto.CazaApi.buscar('tv', []), { message: 'API no disponible' });
  });

  test('si la respuesta no trae la lista de ofertas lanza «Respuesta inválida»', async () => {
    const { contexto } = cargarApi({ responder: () => json({ productos: [] }) });
    await assert.rejects(contexto.CazaApi.buscar('tv', []), { message: 'Respuesta inválida de la API' });
  });
});
