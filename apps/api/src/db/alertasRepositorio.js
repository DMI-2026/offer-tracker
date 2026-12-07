// apps/api/src/db/alertasRepositorio.js
// Capa de persistencia de alertas (D-10, A-04, M-07). Dos modos con la misma
// interfaz asíncrona (crear, guardar, listarPorUsuario, contarPorUsuario,
// contarTotal). `crear` nunca pisa un documento existente (ranuras C-21):
// - firestore: colección `alertas` del proyecto, con el mismo documento que
//   escribe la app (uid, termino, objetivo_centavos, activa, creado). Es la
//   fuente de verdad: no hay caché local que pueda divergir.
// - memoria / archivo (ALERTAS_JSON): desarrollo local y pruebas.
// Se activa Firestore con ALERTAS_DB=firestore y la cuenta de servicio (src/firebaseAdmin.js).

const fs = require('node:fs');
const path = require('node:path');

const COLECCION_POR_DEFECTO = 'alertas';

// firebase-admin informa «el documento ya existe» con el código gRPC 6.
function esYaExiste(error) {
  return Boolean(
    error && (error.code === 6 || error.code === 'already-exists' || error.code === 'ALREADY_EXISTS'),
  );
}

/** Alerta de la API → documento de Firestore (el formato de la app). */
function aDocumentoFirestore(alerta) {
  return {
    uid: alerta.usuarioId,
    termino: alerta.productoId,
    objetivo_centavos: alerta.montoObjetivoCentavos,
    activa: alerta.estado === 'activa',
    creado: alerta.creadoEn,
  };
}

/**
 * Documento de Firestore → alerta de la API. Devuelve null si el documento no
 * tiene la forma que exigen las reglas, para ignorarlo sin romper la lista.
 */
function desdeDocumentoFirestore(id, datos) {
  if (
    !datos ||
    typeof datos.uid !== 'string' ||
    typeof datos.termino !== 'string' ||
    !Number.isInteger(datos.objetivo_centavos) ||
    datos.objetivo_centavos <= 0 ||
    typeof datos.activa !== 'boolean' ||
    typeof datos.creado !== 'string'
  ) {
    return null;
  }
  return {
    id,
    usuarioId: datos.uid,
    productoId: datos.termino,
    montoObjetivoCentavos: datos.objetivo_centavos,
    moneda: 'MXN',
    estado: datos.activa ? 'activa' : 'atendida',
    creadoEn: datos.creado,
  };
}

function crearRepositorioFirestore({ db, coleccion, registrarError }) {
  const alertas = () => db.collection(coleccion);
  const delUsuario = (uid) => alertas().where('uid', '==', uid);

  return {
    modo: 'firestore',
    /** Crea el documento solo si el ID está libre; false si ya existe. */
    async crear(alerta) {
      try {
        await alertas().doc(alerta.id).create(aDocumentoFirestore(alerta));
        return true;
      } catch (error) {
        if (esYaExiste(error)) return false;
        throw error;
      }
    },
    async guardar(alerta) {
      await alertas().doc(alerta.id).set(aDocumentoFirestore(alerta));
      return alerta;
    },
    async listarPorUsuario(uid) {
      const snapshot = await delUsuario(uid).get();
      const resultado = [];
      for (const documento of snapshot.docs) {
        const alerta = desdeDocumentoFirestore(documento.id, documento.data());
        if (alerta) resultado.push(alerta);
        else registrarError('[db/alertas] documento ignorado por formato inválido');
      }
      return resultado;
    },
    async contarPorUsuario(uid) {
      return (await delUsuario(uid).count().get()).data().count;
    },
    async contarTotal() {
      return (await alertas().count().get()).data().count;
    },
  };
}

function leerArchivoInicial(rutaArchivo) {
  if (!rutaArchivo) return [];
  try {
    const crudo = JSON.parse(fs.readFileSync(rutaArchivo, 'utf8'));
    return Array.isArray(crudo) ? crudo : [];
  } catch {
    return [];
  }
}

function escribirArchivoAtomico(rutaArchivo, alertas) {
  const carpeta = path.dirname(rutaArchivo);
  if (!fs.existsSync(carpeta)) fs.mkdirSync(carpeta, { recursive: true });
  const temporal = `${rutaArchivo}.tmp`;
  fs.writeFileSync(temporal, JSON.stringify(alertas), 'utf8');
  fs.renameSync(temporal, rutaArchivo);
}

function crearRepositorioLocal({ rutaArchivo, iniciales }) {
  const registros = Array.isArray(iniciales)
    ? [...iniciales]
    : leerArchivoInicial(rutaArchivo);
  const delUsuario = (uid) => registros.filter((a) => a.usuarioId === uid);

  function guardar(alerta) {
    // Si el archivo no se puede escribir, la alerta no queda a medias en
    // memoria: el error sube y la API no responde 201.
    if (rutaArchivo) escribirArchivoAtomico(rutaArchivo, [...registros, alerta]);
    registros.push(alerta);
    return alerta;
  }

  return {
    modo: rutaArchivo ? 'archivo' : 'memoria',
    async crear(alerta) {
      if (registros.some((a) => a.id === alerta.id)) return false;
      guardar(alerta);
      return true;
    },
    async guardar(alerta) {
      return guardar(alerta);
    },
    async listarPorUsuario(uid) {
      return delUsuario(uid);
    },
    async contarPorUsuario(uid) {
      return delUsuario(uid).length;
    },
    async contarTotal() {
      return registros.length;
    },
  };
}

function firestoreDesdeEntorno() {
  if (process.env.ALERTAS_DB !== 'firestore') return null;
  // Comparte la app de firebase-admin con la verificación de tokens.
  return require('../firebaseAdmin').obtenerFirestore();
}

/**
 * @param {object} [opciones]
 * @param {object|null} [opciones.db] Instancia de Firestore (firebase-admin)
 * @param {string} [opciones.coleccion]
 * @param {string} [opciones.rutaArchivo] Respaldo JSON del modo local
 * @param {Array<object>} [opciones.iniciales] Datos iniciales del modo local
 * @param {Function} [opciones.registrarError]
 */
function crearRepositorioAlertas({
  db = firestoreDesdeEntorno(),
  coleccion = COLECCION_POR_DEFECTO,
  rutaArchivo = process.env.ALERTAS_JSON || '',
  iniciales,
  registrarError = console.error,
} = {}) {
  if (db) return crearRepositorioFirestore({ db, coleccion, registrarError });
  return crearRepositorioLocal({ rutaArchivo, iniciales });
}

module.exports = {
  COLECCION_POR_DEFECTO,
  aDocumentoFirestore,
  desdeDocumentoFirestore,
  crearRepositorioAlertas,
};
