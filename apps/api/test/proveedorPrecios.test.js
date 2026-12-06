// apps/api/test/proveedorPrecios.test.js
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const {
  buscarEnProveedor,
  validarOferta,
} = require('../src/servicios/proveedorPreciosServicio');
const productosServicio = require('../src/servicios/productosServicio');

const ofertaValida = {
  id: 'p-1',
  nombre: 'Audífonos',
  tienda: 'Tienda',
  precioCentavos: 49900,
  moneda: 'MXN',
  enlace: 'https://tienda.ejemplo.com/p-1',
  actualizadoEn: '2026-11-28T10:00:00.000Z',
};

function respuestaJson(datos, ok = true, status = 200) {
  return Promise.resolve({ ok, status, json: async () => datos });
}

describe('F3: proveedor de precios', () => {
  test('sin URL configurada usa el catálogo simulado', async () => {
    const resultado = await buscarEnProveedor('audifonos', { url: '' });
    assert.equal(resultado.configurado, false);
    assert.deepEqual(resultado.ofertas, []);

    const api = await productosServicio.buscarOfertasRemotas('audifonos', {
      url: '',
    });
    assert.equal(api.fuente, 'catalogo-simulado');
  });

  test('consulta la URL configurada con credencial y valida la respuesta', async () => {
    let vista;
    const resultado = await buscarEnProveedor('audifonos', {
      url: 'https://proveedor.ejemplo.com/precios',
      clave: 'clave-de-prueba',
      fetchFn: async (url, opciones) => {
        vista = { url, opciones };
        return respuestaJson({ ofertas: [ofertaValida] });
      },
    });

    assert.equal(resultado.configurado, true);
    assert.equal(resultado.ofertas.length, 1);
    assert.ok(vista.url.includes('q=audifonos'));
    assert.equal(vista.opciones.headers.Authorization, 'Bearer clave-de-prueba');
    assert.ok(vista.opciones.signal);
  });

  test('rechaza ofertas inválidas del proveedor', () => {
    assert.throws(
      () => validarOferta({ ...ofertaValida, precioCentavos: '49900' }),
      /inválida/,
    );
    assert.throws(
      () => validarOferta({ ...ofertaValida, enlace: 'http://inseguro' }),
      /inválida/,
    );
    assert.throws(
      () => validarOferta({ ...ofertaValida, img: 'javascript:alert(1)' }),
      /inválida/,
    );
    assert.throws(
      () => validarOferta({ ...ofertaValida, enlace: `https://x.test/${'a'.repeat(2100)}` }),
      /inválida/,
    );
    assert.doesNotThrow(() => validarOferta({ ...ofertaValida, img: '' }));
    assert.doesNotThrow(() =>
      validarOferta({ ...ofertaValida, img: 'https://cdn.test/foto.jpg' }),
    );
  });

  test('consume el JSON real de Promodescuentos y filtra por texto', async () => {
    const resultado = await buscarEnProveedor('audifonos', {
      formato: 'promodescuentos',
      datosOfertas: {
        actualizadoEn: '2026-12-02T22:00:00.000Z',
        ofertas: [
          {
            id: 'r1',
            titulo: 'Audífonos Sony',
            tienda: 'Amazon',
            precioCentavos: 99900,
            moneda: 'MXN',
            imagen: 'https://static.ejemplo/audifonos.jpg',
            enlace: 'https://www.promodescuentos.com/ofertas/r1',
            categoria: 'Audio',
            fecha: '2026-12-02T21:00:00.000Z',
          },
          {
            id: 'r2',
            titulo: 'Detergente',
            tienda: 'Mercado Libre',
            precioCentavos: 10000,
            moneda: 'MXN',
            enlace: 'https://www.promodescuentos.com/ofertas/r2',
            categoria: 'Hogar',
            fecha: '2026-12-02T21:00:00.000Z',
          },
        ],
      },
    });

    assert.equal(resultado.configurado, true);
    assert.equal(resultado.fuente, 'promodescuentos');
    assert.equal(resultado.ofertas.length, 2);
    assert.equal(resultado.ofertas[0].nombre, 'Audífonos Sony');
    assert.ok(resultado.ofertas[0].img.startsWith('https://images.weserv.nl/'));
  });

  test('filtra solo el ítem inválido y conserva los válidos', async () => {
    const resultado = await buscarEnProveedor('audifonos', {
      formato: 'promodescuentos',
      datosOfertas: {
        actualizadoEn: '2026-12-02T22:00:00.000Z',
        ofertas: [
          {
            id: 'ok',
            titulo: 'Audífonos válidos',
            tienda: 'Amazon',
            precioCentavos: 99900,
            moneda: 'MXN',
            enlace: 'https://www.promodescuentos.com/ofertas/ok',
            fecha: '2026-12-02T21:00:00.000Z',
          },
          {
            id: 'malo',
            titulo: 'Enlace inseguro',
            tienda: 'Tienda',
            precioCentavos: 10000,
            moneda: 'MXN',
            enlace: 'http://inseguro.test/x',
            fecha: '2026-12-02T21:00:00.000Z',
          },
        ],
      },
    });
    assert.equal(resultado.ofertas.length, 1);
    assert.equal(resultado.ofertas[0].nombre, 'Audífonos válidos');
  });

  test('un proveedor que falla no rompe la búsqueda: usa respaldo y avisa', async () => {
    const api = await productosServicio.buscarOfertasRemotas('audifonos', {
      url: 'https://proveedor.ejemplo.com/precios',
      fetchFn: async () => {
        throw new Error('Timeout');
      },
    });
    assert.equal(api.fuente, 'catalogo-simulado');
    assert.ok(api.aviso);
    assert.ok(api.ofertas.length >= 3);
  });
});
