// apps/api/test/alertasRepositorio.test.js
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {
  crearRepositorioAlertas,
  aDocumentoFirestore,
  desdeDocumentoFirestore,
} = require('../src/db/alertasRepositorio');
const { crearServicioAlertas } = require('../src/servicios/alertasServicio');
const { crearFirestoreFalso } = require('./ayudas/firestoreFalso');

// C-21: el ID de una alerta es la ranura `{uid}_0` a `{uid}_49`.
const RANURA = /^uid-1_([0-9]|[1-4][0-9])$/;

describe('db/alertasRepositorio (D-10, A-04, M-07)', () => {
  test('mapea entre la alerta de la API y el documento que escribe la app', () => {
    const alertaApi = {
      id: 'alerta-1',
      usuarioId: 'uid-ana',
      productoId: 'Audífonos Bluetooth',
      montoObjetivoCentavos: 45000,
      moneda: 'MXN',
      estado: 'activa',
      creadoEn: '2026-12-05T18:00:00.000Z',
    };

    assert.deepEqual(aDocumentoFirestore(alertaApi), {
      uid: 'uid-ana',
      termino: 'Audífonos Bluetooth',
      objetivo_centavos: 45000,
      activa: true,
      creado: '2026-12-05T18:00:00.000Z',
    });
    assert.deepEqual(
      desdeDocumentoFirestore('alerta-1', aDocumentoFirestore(alertaApi)),
      alertaApi,
    );

    // También lee documentos creados directamente desde la app Flutter
    const desdeMovil = desdeDocumentoFirestore('mov-9', {
      uid: 'uid-ana',
      termino: 'Monitor 24"',
      objetivo_centavos: 219900,
      activa: false,
      creado: '2026-12-05T19:00:00.000Z',
    });
    assert.deepEqual(desdeMovil, {
      id: 'mov-9',
      usuarioId: 'uid-ana',
      productoId: 'Monitor 24"',
      montoObjetivoCentavos: 219900,
      moneda: 'MXN',
      estado: 'atendida',
      creadoEn: '2026-12-05T19:00:00.000Z',
    });

    // Un documento mal formado se ignora en lugar de inventar valores.
    assert.equal(desdeDocumentoFirestore('x', { uid: 'uid-ana', termino: 42 }), null);
    assert.equal(desdeDocumentoFirestore('x', undefined), null);
  });

  test('guarda en Cloud Firestore y lista las alertas previas del usuario', async () => {
    const dbFalso = crearFirestoreFalso({
      iniciales: {
        'remota-1': {
          uid: 'uid-1',
          termino: 'Teclado mecánico',
          objetivo_centavos: 79900,
          activa: true,
          creado: '2026-12-04T12:00:00.000Z',
        },
        'remota-ajena': {
          uid: 'uid-2',
          termino: 'Mouse',
          objetivo_centavos: 29900,
          activa: true,
          creado: '2026-12-04T12:00:00.000Z',
        },
      },
    });

    const repositorio = crearRepositorioAlertas({ db: dbFalso });
    assert.equal(repositorio.modo, 'firestore');

    const servicio = crearServicioAlertas({ repositorio });
    const creada = await servicio.crearAlerta({
      usuarioId: 'uid-1',
      productoId: 'Control inalámbrico',
      montoObjetivoCentavos: 85000,
    });

    assert.match(creada.id, RANURA);
    assert.equal(creada.id, 'uid-1_0');
    assert.equal(dbFalso.documentos.get(creada.id).uid, 'uid-1');

    const delUsuario = await servicio.listarAlertas('uid-1');
    assert.deepEqual(delUsuario.map((a) => a.id).sort(), [creada.id, 'remota-1'].sort());
    assert.equal(await repositorio.contarTotal(), 3);
    assert.equal(await repositorio.contarPorUsuario('uid-1'), 2);
  });

  test('si Firestore falla, la alerta no se crea y se registra solo el código', async () => {
    const erroresRegistrados = [];
    const dbCaido = crearFirestoreFalso({
      escribir: async () => {
        const err = new Error('Firestore no disponible');
        err.code = 'UNAVAILABLE';
        throw err;
      },
    });
    const servicio = crearServicioAlertas({
      repositorio: crearRepositorioAlertas({ db: dbCaido }),
      registrarError: (prefijo, codigo) => erroresRegistrados.push(`${prefijo} ${codigo}`),
    });

    await assert.rejects(
      servicio.crearAlerta({
        usuarioId: 'uid-respaldo',
        productoId: 'Smartwatch',
        montoObjetivoCentavos: 47800,
      }),
      (error) => error.estado === 503 && error.codigo === 'ALERTAS_NO_DISPONIBLE',
    );
    assert.deepEqual(await servicio.listarAlertas('uid-respaldo'), []);
    assert.deepEqual(erroresRegistrados, ['[alertas] no se pudo guardar: UNAVAILABLE']);
  });

  test('persiste de forma atómica en archivo JSON y recarga el estado', async () => {
    const dirTemporal = fs.mkdtempSync(path.join(os.tmpdir(), 'caza-db-'));
    const archivo = path.join(dirTemporal, 'alertas.json');

    try {
      const repoEscritura = crearRepositorioAlertas({ db: null, rutaArchivo: archivo });
      assert.equal(repoEscritura.modo, 'archivo');

      await repoEscritura.guardar({
        id: '550e8400-e29b-41d4-a716-446655440000',
        usuarioId: 'uid-archivo',
        productoId: 'Laptop 14"',
        montoObjetivoCentavos: 899900,
        moneda: 'MXN',
        estado: 'activa',
        creadoEn: '2026-12-05T20:00:00.000Z',
      });

      const repoLectura = crearRepositorioAlertas({ db: null, rutaArchivo: archivo });
      const recuperadas = await repoLectura.listarPorUsuario('uid-archivo');
      assert.equal(recuperadas.length, 1);
      assert.equal(recuperadas[0].productoId, 'Laptop 14"');
    } finally {
      fs.rmSync(dirTemporal, { recursive: true, force: true });
    }
  });

  test('si el archivo no se puede escribir, la alerta no queda en memoria', async () => {
    const dirTemporal = fs.mkdtempSync(path.join(os.tmpdir(), 'caza-db-'));
    // Una carpeta con el nombre del archivo hace fallar el rename.
    const archivo = path.join(dirTemporal, 'alertas.json');
    fs.mkdirSync(archivo);
    try {
      const repositorio = crearRepositorioAlertas({ db: null, rutaArchivo: archivo });
      await assert.rejects(
        repositorio.guardar({ id: 'a', usuarioId: 'uid-x', productoId: 'P' }),
      );
      assert.equal(await repositorio.contarPorUsuario('uid-x'), 0);
    } finally {
      fs.rmSync(dirTemporal, { recursive: true, force: true });
    }
  });
});
