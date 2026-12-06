// apps/api/src/db/alertasRepositorio.js
// Capa de persistencia de alertas (D-10, A-04, C-06).
// Usa Cloud Firestore (vía firebase-admin, mismo proyecto offer-tracker-10c)
// cuando se inyecta una instancia o se configura ALERTAS_DB=firestore con
// FIREBASE_SERVICE_ACCOUNT_JSON; de lo contrario mantiene respaldo en memoria
// y archivo JSON opcional para desarrollo local y pruebas deterministas.

const fs = require('node:fs');
const path = require('node:path');

const COLECCION_POR_DEFECTO = 'alertas';

function aDocumentoFirestore(alerta) {
  return {
    uid: alerta.usuarioId,
    usuarioId: alerta.usuarioId,
    termino: alerta.productoId,
    productoId: alerta.productoId,
    objetivo_centavos: alerta.montoObjetivoCentavos,
    montoObjetivoCentavos: alerta.montoObjetivoCentavos,
    moneda: alerta.moneda,
    activa: alerta.estado === 'activa',
    estado: alerta.estado,
    creado: alerta.creadoEn,
    creadoEn: alerta.creadoEn,
  };
}

function desdeDocumentoFirestore(id, datos = {}) {
  const estadoExplicito =
    typeof datos.estado === 'string' && datos.estado
      ? datos.estado
      : datos.activa === false
        ? 'atendida'
        : 'activa';
  return {
    id,
    usuarioId: String(datos.usuarioId || datos.uid || ''),
    productoId: String(datos.productoId || datos.termino || ''),
    montoObjetivoCentavos: Number(
      datos.montoObjetivoCentavos ?? datos.objetivo_centavos ?? 0,
    ),
    moneda: typeof datos.moneda === 'string' && datos.moneda ? datos.moneda : 'MXN',
    estado: estadoExplicito,
    creadoEn: String(datos.creadoEn || datos.creado || ''),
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

function escribirArchivoAtomico(rutaArchivo, alertas, registrarError) {
  if (!rutaArchivo) return;
  try {
    const carpeta = path.dirname(rutaArchivo);
    if (!fs.existsSync(carpeta)) fs.mkdirSync(carpeta, { recursive: true });
    const temporal = `${rutaArchivo}.tmp`;
    fs.writeFileSync(temporal, JSON.stringify(alertas), 'utf8');
    fs.renameSync(temporal, rutaArchivo);
  } catch (error) {
    registrarError('[db/alertas] no se pudo persistir en archivo:', error.message);
  }
}

function obtenerFirestoreDesdeEntorno() {
  if (process.env.ALERTAS_DB !== 'firestore') return null;
  const credencial = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  if (!credencial) return null;
  const admin = require('firebase-admin');
  const app = admin.apps.length
    ? admin.app()
    : admin.initializeApp({
        credential: admin.credential.cert(JSON.parse(credencial)),
      });
  return app.firestore();
}

/**
 * Crea un repositorio de alertas con caché local inmediata y sincronización
 * opcional hacia Cloud Firestore.
 */
function crearRepositorioAlertas({
  db = obtenerFirestoreDesdeEntorno(),
  coleccion = COLECCION_POR_DEFECTO,
  rutaArchivo = process.env.ALERTAS_JSON || '',
  iniciales,
  registrarError = console.error,
} = {}) {
  const registros = Array.isArray(iniciales)
    ? [...iniciales]
    : leerArchivoInicial(rutaArchivo);

  function contarTotal() {
    return registros.length;
  }

  function contarPorUsuario(uid) {
    return registros.filter((a) => a.usuarioId === uid).length;
  }

  function listarPorUsuario(uid) {
    if (typeof uid !== 'string' || !uid) return [];
    return registros.filter((a) => a.usuarioId === uid);
  }

  async function guardarRemoto(alerta) {
    if (!db) return false;
    await db
      .collection(coleccion)
      .doc(alerta.id)
      .set(aDocumentoFirestore(alerta));
    return true;
  }

  async function listarRemoto(uid) {
    if (typeof uid !== 'string' || !uid) return [];
    if (!db) return listarPorUsuario(uid);
    const snapshot = await db
      .collection(coleccion)
      .where('uid', '==', uid)
      .get();
    return snapshot.docs.map((doc) =>
      desdeDocumentoFirestore(doc.id, doc.data()),
    );
  }

  async function sincronizarUsuarioDesdeNube(uid) {
    if (!db || typeof uid !== 'string' || !uid) return listarPorUsuario(uid);
    const remotas = await listarRemoto(uid);
    const idsLocales = new Set(registros.map((a) => a.id));
    for (const remota of remotas) {
      if (!idsLocales.has(remota.id)) {
        registros.push(remota);
      }
    }
    return listarPorUsuario(uid);
  }

  function guardar(alerta) {
    registros.push(alerta);
    escribirArchivoAtomico(rutaArchivo, registros, registrarError);
    if (db) {
      guardarRemoto(alerta).catch((error) => {
        registrarError(
          '[db/alertas] fallo al replicar en Firestore:',
          error && error.code ? error.code : 'ERROR_FIRESTORE',
        );
      });
    }
    return alerta;
  }

  return {
    modo: db ? 'firestore' : rutaArchivo ? 'archivo' : 'memoria',
    contarTotal,
    contarPorUsuario,
    listarPorUsuario,
    guardar,
    guardarRemoto,
    listarRemoto,
    sincronizarUsuarioDesdeNube,
  };
}

module.exports = {
  COLECCION_POR_DEFECTO,
  aDocumentoFirestore,
  desdeDocumentoFirestore,
  crearRepositorioAlertas,
};
