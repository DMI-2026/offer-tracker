// apps/api/src/db/perfilesRepositorio.js
// Perfil `usuarios/{uid}` de quien se registra o entra desde la web por la
// API (#103, M-08). Es el mismo documento que escribe la app ({correo, nombre})
// y con los mismos límites que firestore.rules (correo 3–254, nombre 0–60,
// sin otras claves), aunque firebase-admin no pase por las reglas.
// Solo se crea si falta (`create`): nunca se pisa un perfil existente.
// Se activa con ALERTAS_DB=firestore, igual que las alertas; sin esa variable
// no hay perfil que guardar y no se abre ninguna conexión.

const { validarCorreo, limpiar, contieneControl, LIMITES } = require('../dominio/validacion');

const COLECCION_USUARIOS = 'usuarios';
const MAX_UID = 128;
// Firestore responde ALREADY_EXISTS (código gRPC 6) si `create` encuentra el documento.
const YA_EXISTE = 6;

/** Recorta a `max` unidades sin partir un emoji (par sustituto) a la mitad. */
function recortarSeguro(valor, max) {
  let resultado = '';
  for (const caracter of valor) {
    if (resultado.length + caracter.length > max) break;
    resultado += caracter;
  }
  return resultado.trim();
}

/**
 * Documento del perfil o null si el correo no cumple las reglas. El nombre
 * se limpia (sin controles ni espacios de más) y se recorta a 60.
 * @param {{correo?: unknown, nombre?: unknown}} datos
 * @returns {{correo: string, nombre: string}|null}
 */
function documentoDePerfil({ correo, nombre } = {}) {
  const correoLimpio = typeof correo === 'string' ? correo.trim() : '';
  if (validarCorreo(correoLimpio)) return null;
  const nombreTexto = typeof nombre === 'string' ? nombre : '';
  const sinControles = limpiar(nombreTexto.replace(/[\u0000-\u001f\u007f]/g, ' '));
  return {
    correo: correoLimpio,
    nombre: recortarSeguro(sinControles, LIMITES.nombre.max),
  };
}

function uidValido(uid) {
  return (
    typeof uid === 'string' &&
    uid.trim() === uid &&
    uid.length > 0 &&
    uid.length <= MAX_UID &&
    !uid.includes('/') &&
    !contieneControl(uid)
  );
}

function yaExiste(error) {
  return !!error && (error.code === YA_EXISTE || error.code === 'already-exists');
}

function crearRepositorioPerfiles({ db, coleccion = COLECCION_USUARIOS }) {
  /**
   * Crea el perfil si no existe. Devuelve true si lo escribió, false si ya
   * existía o si los datos no son válidos (en ese caso no escribe nada).
   * Cualquier otro error de Firestore se lanza para que quien llama lo registre.
   */
  async function asegurar(uid, perfil) {
    const documento = documentoDePerfil(perfil);
    if (!uidValido(uid) || !documento) return false;
    try {
      await db.collection(coleccion).doc(uid).create(documento);
      return true;
    } catch (error) {
      if (yaExiste(error)) return false;
      throw error;
    }
  }

  return { asegurar };
}

/**
 * Función `guardarPerfil(uid, {correo, nombre})` según el entorno, o null si
 * la API no usa Firestore. Lee solo la variable: Firestore se obtiene en el
 * primer uso, así requerir la API (pruebas, desarrollo) no conecta a nada.
 * @param {Record<string, string|undefined>} [env]
 * @param {() => object} [obtenerDb]
 */
function guardarPerfilDesdeEntorno(
  env = process.env,
  obtenerDb = () => require('../firebaseAdmin').obtenerFirestore()
) {
  if (env.ALERTAS_DB !== 'firestore') return null;
  let repositorio;
  // async: si falta la credencial, el error llega como rechazo, no como excepción.
  return async (uid, perfil) => {
    if (!repositorio) repositorio = crearRepositorioPerfiles({ db: obtenerDb() });
    return repositorio.asegurar(uid, perfil);
  };
}

module.exports = {
  COLECCION_USUARIOS,
  documentoDePerfil,
  crearRepositorioPerfiles,
  guardarPerfilDesdeEntorno,
};
