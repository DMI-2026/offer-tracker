// apps/api/test/alertasFirestore.test.js
// POST/GET /api/alertas con el repositorio de Firestore (#67, M-07): el
// documento es el mismo que escribe la app, la respuesta espera a Firestore y
// la lista sale de Firestore, no de una caché local.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { crearApp } = require('../src/app');
const { crearRepositorioAlertas } = require('../src/db/alertasRepositorio');
const { crearServicioAlertas } = require('../src/servicios/alertasServicio');
const { crearFirestoreFalso } = require('./ayudas/firestoreFalso');

const USUARIO = { uid: 'usr-test', correo: 'u@example.com', correoVerificado: true };

// Los campos que firestore.rules permite en alertas/{id} (hasOnly).
function camposPermitidosPorReglas() {
  const reglas = fs.readFileSync(
    path.join(__dirname, '..', '..', 'mobile', 'firestore.rules'),
    'utf8',
  );
  const bloque = reglas.slice(reglas.indexOf('match /alertas/{id}'));
  const lista = bloque.match(/hasOnly\(\[([^\]]*)\]/)[1];
  return lista.match(/'([^']+)'/g).map((campo) => campo.slice(1, -1)).sort();
}

async function conServidor(db, prueba, { registrarError = () => {} } = {}) {
  const repositorio = crearRepositorioAlertas({ db });
  const servicio = crearServicioAlertas({ repositorio, registrarError });
  const app = crearApp({
    opcionesProveedor: { formato: 'generico', url: '' },
    limites: { global: 1000, productos: 1000, alertas: 1000, auth: 1000 },
    verificarToken: async () => USUARIO,
    alertas: servicio,
  });
  const servidor = await new Promise((resolve) => {
    const s = app.listen(0, () => resolve(s));
  });
  const url = `http://127.0.0.1:${servidor.address().port}/api/alertas`;
  try {
    await prueba(url);
  } finally {
    await new Promise((resolve) => servidor.close(resolve));
  }
}

function crear(url, cuerpo) {
  return fetch(url, {
    method: 'POST',
    headers: { Authorization: 'Bearer t', 'Content-Type': 'application/json' },
    body: JSON.stringify(cuerpo),
  });
}

function listar(url) {
  return fetch(url, { headers: { Authorization: 'Bearer t' } });
}

describe('alertas en Firestore (#67)', () => {
  test('guarda exactamente los campos que permiten las reglas, con el formato de la app', async () => {
    const db = crearFirestoreFalso();
    await conServidor(db, async (url) => {
      const res = await crear(url, { productoId: 'Audífonos', montoObjetivoCentavos: 45000 });
      assert.equal(res.status, 201);
      const { alerta } = await res.json();
      const guardado = db.documentos.get(alerta.id);
      assert.deepEqual(Object.keys(guardado).sort(), camposPermitidosPorReglas());
      assert.deepEqual(guardado, {
        uid: 'usr-test',
        termino: 'Audífonos',
        objetivo_centavos: 45000,
        activa: true,
        creado: alerta.creadoEn,
      });
    });
  });

  test('responde 201 solo después de que Firestore confirma la escritura', async () => {
    let confirmar;
    const db = crearFirestoreFalso({
      escribir: () => new Promise((resolve) => (confirmar = resolve)),
    });
    await conServidor(db, async (url) => {
      let respondio = false;
      const peticion = crear(url, { productoId: 'Monitor', montoObjetivoCentavos: 219900 })
        .then((res) => {
          respondio = true;
          return res;
        });
      // Espera a que la petición llegue a la escritura (en un runner lento
      // tardaba más de 50 ms y `confirmar` aún no existía) y un poco más para
      // comprobar que no respondió antes de confirmar.
      const limite = Date.now() + 5000;
      while (!confirmar && Date.now() < limite) {
        await new Promise((resolve) => setTimeout(resolve, 10));
      }
      assert.equal(typeof confirmar, 'function', 'la petición debe llegar a la escritura');
      await new Promise((resolve) => setTimeout(resolve, 50));
      assert.equal(respondio, false, 'no debe responder antes de que Firestore confirme');
      confirmar();
      assert.equal((await peticion).status, 201);
    });
  });

  test('si Firestore falla responde 503 y no queda una alerta fantasma', async () => {
    const errores = [];
    const db = crearFirestoreFalso({
      escribir: async () => {
        const error = new Error('Firestore no disponible');
        error.code = 'unavailable';
        throw error;
      },
    });
    await conServidor(
      db,
      async (url) => {
        const res = await crear(url, { productoId: 'Teclado', montoObjetivoCentavos: 79900 });
        assert.equal(res.status, 503);
        assert.equal((await res.json()).codigo, 'ALERTAS_NO_DISPONIBLE');
        assert.deepEqual(await (await listar(url)).json(), { total: 0, alertas: [] });
      },
      { registrarError: (...partes) => errores.push(partes.join(' ')) },
    );
    // Se registra el código del error, no el mensaje ni los datos.
    assert.deepEqual(errores, ['[alertas] no se pudo guardar: unavailable']);
  });

  test('lista desde Firestore las alertas del token, incluidas las creadas en la app', async () => {
    const db = crearFirestoreFalso({
      iniciales: {
        'desde-app': {
          uid: 'usr-test',
          termino: 'Control inalámbrico',
          objetivo_centavos: 85000,
          activa: false,
          creado: '2026-12-04T12:00:00.000Z',
        },
        'de-otra-cuenta': {
          uid: 'usr-otro',
          termino: 'Mouse',
          objetivo_centavos: 29900,
          activa: true,
          creado: '2026-12-04T12:00:00.000Z',
        },
        'mal-formada': { uid: 'usr-test', termino: 42 },
      },
    });
    await conServidor(db, async (url) => {
      const res = await listar(url);
      assert.equal(res.status, 200);
      assert.deepEqual(await res.json(), {
        total: 1,
        alertas: [
          {
            id: 'desde-app',
            usuarioId: 'usr-test',
            productoId: 'Control inalámbrico',
            montoObjetivoCentavos: 85000,
            moneda: 'MXN',
            estado: 'atendida',
            creadoEn: '2026-12-04T12:00:00.000Z',
          },
        ],
      });
    });
  });

  test('el tope por usuario cuenta las alertas guardadas en Firestore', async () => {
    const iniciales = {};
    for (let i = 0; i < 50; i += 1) {
      iniciales[`a${i}`] = {
        uid: 'usr-test',
        termino: `Producto ${i}`,
        objetivo_centavos: 1000,
        activa: true,
        creado: '2026-12-04T12:00:00.000Z',
      };
    }
    await conServidor(crearFirestoreFalso({ iniciales }), async (url) => {
      const res = await crear(url, { productoId: 'Uno más', montoObjetivoCentavos: 1000 });
      // C-21: lleno es un conflicto con el estado del usuario, no un rate limit.
      assert.equal(res.status, 409);
      assert.equal((await res.json()).codigo, 'LIMITE_ALERTAS');
    });
  });

  test('solo acepta MXN: el documento de la app no guarda moneda', async () => {
    const db = crearFirestoreFalso();
    await conServidor(db, async (url) => {
      const res = await crear(url, {
        productoId: 'Laptop',
        montoObjetivoCentavos: 899900,
        moneda: 'USD',
      });
      assert.equal(res.status, 400);
      assert.equal(db.documentos.size, 0);
    });
  });
});
