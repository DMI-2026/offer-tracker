// apps/api/test/alertasRanuras.test.js
// C-21: la API crea las alertas con el mismo ID de ranura que la app y que
// exigen las reglas (`{uid}_0` a `{uid}_49`), usa la primera libre, nunca pisa
// una ranura ocupada y responde 409 LIMITE_ALERTAS cuando están llenas.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { crearServicioAlertas } = require('../src/servicios/alertasServicio');
const { crearRepositorioAlertas } = require('../src/db/alertasRepositorio');
const { crearFirestoreFalso } = require('./ayudas/firestoreFalso');

const UID = 'uid-ranuras';
const PARAMS = { usuarioId: UID, productoId: 'Monitor', montoObjetivoCentavos: 199900 };

function documento(termino = 'Previa', uid = UID) {
  return {
    uid,
    termino,
    objetivo_centavos: 1000,
    activa: true,
    creado: '2026-12-04T12:00:00.000Z',
  };
}

function servicioFirestore(db) {
  return crearServicioAlertas({
    repositorio: crearRepositorioAlertas({ db }),
    registrarError: () => {},
  });
}

describe('alertas: ranuras {uid}_N (C-21)', () => {
  test('el patrón de ranura coincide con ranuraDeAlerta de firestore.rules', () => {
    const reglas = fs.readFileSync(
      path.join(__dirname, '..', '..', 'mobile', 'firestore.rules'),
      'utf8',
    );
    assert.match(reglas, /request\.auth\.uid \+ "_\(\[0-9\]\|\[1-4\]\[0-9\]\)"/);
  });

  test('en memoria usa ranuras consecutivas', async () => {
    const servicio = crearServicioAlertas({
      repositorio: crearRepositorioAlertas({ db: null, rutaArchivo: '' }),
    });
    const primera = await servicio.crearAlerta(PARAMS);
    const segunda = await servicio.crearAlerta(PARAMS);
    assert.equal(primera.id, `${UID}_0`);
    assert.equal(segunda.id, `${UID}_1`);
  });

  test('en Firestore ocupa la primera ranura libre (reutiliza las borradas)', async () => {
    const db = crearFirestoreFalso({
      iniciales: {
        [`${UID}_0`]: documento(),
        [`${UID}_2`]: documento(),
        // Una ranura «1» de otra cuenta no ocupa la de este usuario.
        'otra_1': documento('Ajena', 'otra'),
      },
    });
    const alerta = await servicioFirestore(db).crearAlerta(PARAMS);
    assert.equal(alerta.id, `${UID}_1`);
    assert.equal(db.documentos.get(`${UID}_1`).termino, 'Monitor');
  });

  test('no pisa una ranura que la app ocupó entre la lectura y la escritura', async () => {
    let carrera = true;
    const db = crearFirestoreFalso({
      escribir: async (id) => {
        // La app crea {uid}_0 justo antes de que la API escriba.
        if (carrera && id === `${UID}_0`) {
          carrera = false;
          db.documentos.set(id, documento('Desde la app'));
        }
      },
    });
    const alerta = await servicioFirestore(db).crearAlerta(PARAMS);
    assert.equal(alerta.id, `${UID}_1`);
    assert.equal(db.documentos.get(`${UID}_0`).termino, 'Desde la app');
    assert.equal(db.documentos.get(`${UID}_1`).termino, 'Monitor');
  });

  test('con las 50 ranuras ocupadas responde 409 LIMITE_ALERTAS sin escribir', async () => {
    const iniciales = {};
    for (let i = 0; i < 50; i += 1) iniciales[`${UID}_${i}`] = documento(`P${i}`);
    const db = crearFirestoreFalso({ iniciales });
    await assert.rejects(servicioFirestore(db).crearAlerta(PARAMS), (error) => {
      assert.equal(error.estado, 409);
      assert.equal(error.codigo, 'LIMITE_ALERTAS');
      assert.match(error.message, /50/);
      return true;
    });
    assert.equal(db.documentos.size, 50);
  });

  test('si todas las ranuras libres se ocupan durante la escritura, responde 409', async () => {
    const db = crearFirestoreFalso({
      escribir: async (id) => {
        db.documentos.set(id, documento('Desde la app'));
      },
    });
    await assert.rejects(
      servicioFirestore(db).crearAlerta(PARAMS),
      (error) => error.estado === 409 && error.codigo === 'LIMITE_ALERTAS',
    );
  });
});
