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
  });

  test('adapta DummyJSON y traduce la consulta al inglés', async () => {
    let vista;
    const resultado = await buscarEnProveedor('audifonos', {
      url: 'https://dummyjson.com/products/search',
      formato: 'dummyjson',
      fetchFn: async (url) => {
        vista = url;
        return respuestaJson({
          products: [
            {
              id: 5,
              title: 'Premium Wireless Headphones',
              brand: 'Apple',
              price: 89.99,
            },
          ],
          total: 1,
        });
      },
    });

    assert.ok(String(vista).includes('q=audio'));
    assert.equal(resultado.configurado, true);
    assert.equal(resultado.ofertas.length, 1);
    assert.equal(resultado.ofertas[0].tienda, 'Apple');
    assert.equal(resultado.ofertas[0].precioCentavos, 8999);
    assert.equal(resultado.ofertas[0].moneda, 'USD');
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
