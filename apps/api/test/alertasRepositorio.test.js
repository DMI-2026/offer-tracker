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

const REGEX_UUID_V4 =
  /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function crearFirestoreFalso({ fallarEscritura = false, iniciales = {} } = {}) {
  const documentos = new Map(Object.entries(iniciales));
  return {
    documentos,
    collection(nombreColeccion) {
      assert.equal(nombreColeccion, 'alertas');
      return {
        doc(id) {
          return {
            async set(datos) {
              if (fallarEscritura) {
                const err = new Error('Firestore no disponible');
                err.code = 'UNAVAILABLE';
                throw err;
              }
              documentos.set(id, datos);
            },
          };
        },
        where(campo, op, valor) {
          assert.equal(campo, 'uid');
          assert.equal(op, '==');
          return {
            async get() {
              const docs = [];
              for (const [id, datos] of documentos.entries()) {
                if (datos.uid === valor) {
                  docs.push({ id, data: () => datos });
                }
              }
              return { docs };
            },
          };
        },
      };
    },
  };
}

describe('db/alertasRepositorio (D-10, A-04)', () => {
  test('mapea bidireccionalmente el esquema compartido entre API y Firestore móvil', () => {
    const alertaApi = {
      id: 'alerta-1',
      usuarioId: 'uid-ana',
      productoId: 'Audífonos Bluetooth',
      montoObjetivoCentavos: 45000,
      moneda: 'MXN',
      estado: 'activa',
      creadoEn: '2026-12-05T18:00:00.000Z',
    };

    const docFirestore = aDocumentoFirestore(alertaApi);
    assert.deepEqual(docFirestore, {
      uid: 'uid-ana',
      usuarioId: 'uid-ana',
      termino: 'Audífonos Bluetooth',
      productoId: 'Audífonos Bluetooth',
      objetivo_centavos: 45000,
      montoObjetivoCentavos: 45000,
      moneda: 'MXN',
      activa: true,
      estado: 'activa',
      creado: '2026-12-05T18:00:00.000Z',
      creadoEn: '2026-12-05T18:00:00.000Z',
    });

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
  });

  test('replica en Cloud Firestore y sincroniza alertas previas del usuario', async () => {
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

    const repositorio = crearRepositorioAlertas({
      db: dbFalso,
      rutaArchivo: '',
      iniciales: [],
    });
    assert.equal(repositorio.modo, 'firestore');

    const servicio = crearServicioAlertas({ repositorio });
    const creada = servicio.crearAlerta({
      usuarioId: 'uid-1',
      productoId: 'Control inalámbrico',
      montoObjetivoCentavos: 85000,
    });

    assert.match(creada.id, REGEX_UUID_V4);
    await new Promise((resolve) => setImmediate(resolve));

    assert.equal(dbFalso.documentos.has(creada.id), true);
    assert.equal(dbFalso.documentos.get(creada.id).uid, 'uid-1');

    const sincronizadas = await repositorio.sincronizarUsuarioDesdeNube('uid-1');
    assert.equal(sincronizadas.length, 2);
    assert.equal(
      sincronizadas.every((a) => a.usuarioId === 'uid-1'),
      true,
    );
  });

  test('si Firestore falla al replicar, conserva el respaldo local y registra código sanitizado', async () => {
    const erroresRegistrados = [];
    const dbCaido = crearFirestoreFalso({ fallarEscritura: true });
    const repositorio = crearRepositorioAlertas({
      db: dbCaido,
      rutaArchivo: '',
      iniciales: [],
      registrarError: (prefijo, codigo) =>
        erroresRegistrados.push(`${prefijo} ${codigo}`),
    });

    const servicio = crearServicioAlertas({ repositorio });
    const alerta = servicio.crearAlerta({
      usuarioId: 'uid-respaldo',
      productoId: 'Smartwatch',
      montoObjetivoCentavos: 47800,
    });

    await new Promise((resolve) => setImmediate(resolve));

    assert.equal(servicio.listarAlertas('uid-respaldo').length, 1);
    assert.equal(servicio.listarAlertas('uid-respaldo')[0].id, alerta.id);
    assert.deepEqual(erroresRegistrados, [
      '[db/alertas] fallo al replicar en Firestore: UNAVAILABLE',
    ]);
  });

  test('persiste de forma atómica en archivo JSON y recarga el estado', () => {
    const dirTemporal = fs.mkdtempSync(path.join(os.tmpdir(), 'caza-db-'));
    const archivo = path.join(dirTemporal, 'alertas.json');

    try {
      const repoEscritura = crearRepositorioAlertas({
        db: null,
        rutaArchivo: archivo,
      });
      assert.equal(repoEscritura.modo, 'archivo');

      repoEscritura.guardar({
        id: '550e8400-e29b-41d4-a716-446655440000',
        usuarioId: 'uid-archivo',
        productoId: 'Laptop 14"',
        montoObjetivoCentavos: 899900,
        moneda: 'MXN',
        estado: 'activa',
        creadoEn: '2026-12-05T20:00:00.000Z',
      });

      const repoLectura = crearRepositorioAlertas({
        db: null,
        rutaArchivo: archivo,
      });
      const recuperadas = repoLectura.listarPorUsuario('uid-archivo');
      assert.equal(recuperadas.length, 1);
      assert.equal(recuperadas[0].productoId, 'Laptop 14"');
    } finally {
      fs.rmSync(dirTemporal, { recursive: true, force: true });
    }
  });
});
