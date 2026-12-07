// apps/api/src/firebaseAdmin.js
// Una sola app de firebase-admin para todo el backend (S4). firebase-admin 14
// solo expone la API modular: initializeApp/cert, getAuth, getFirestore
// y getMessaging (avisos de alertas).
// La credencial (fuera del repositorio) se lee de FIREBASE_SERVICE_ACCOUNT_FILE,
// un archivo de solo lectura como un secreto de Docker, o de
// FIREBASE_SERVICE_ACCOUNT_JSON, el JSON en una sola línea.

const fs = require('node:fs');

let app;

function errorDeConfiguracion(mensaje) {
  const error = new Error(mensaje);
  error.codigo = 'CONFIG';
  return error;
}

/**
 * Crea la app con la credencial dada; si ya existe la app por defecto, la
 * reutiliza en lugar de inicializarla dos veces.
 * @param {string} credencial JSON de la cuenta de servicio en una línea
 */
function crearAppAdmin(credencial) {
  if (!credencial) throw errorDeConfiguracion('Firebase Admin no configurado');
  const { initializeApp, getApps, cert } = require('firebase-admin/app');
  let credencialLista;
  try {
    credencialLista = cert(JSON.parse(credencial));
  } catch {
    throw errorDeConfiguracion('Configuración de Firebase inválida');
  }
  const existentes = getApps();
  if (existentes.length) return existentes[0];
  return initializeApp({ credential: credencialLista });
}

/**
 * Devuelve el texto de la cuenta de servicio según el entorno. El archivo no
 * deja la llave en `docker inspect` ni en el entorno del proceso.
 * @param {Record<string, string|undefined>} [env]
 * @returns {string} JSON de la cuenta o '' si no hay ninguna
 */
function credencialDesdeEntorno(env = process.env) {
  const archivo = env.FIREBASE_SERVICE_ACCOUNT_FILE;
  if (!archivo) return env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
  if (env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    throw errorDeConfiguracion(
      'Define FIREBASE_SERVICE_ACCOUNT_FILE o FIREBASE_SERVICE_ACCOUNT_JSON, no las dos'
    );
  }
  try {
    return fs.readFileSync(archivo, 'utf8');
  } catch {
    // Sin la ruta en el mensaje: los errores llegan a los logs.
    throw errorDeConfiguracion('No se pudo leer el archivo de la cuenta de servicio');
  }
}

function obtenerAppAdmin() {
  if (!app) app = crearAppAdmin(credencialDesdeEntorno());
  return app;
}

function obtenerAuth() {
  const { getAuth } = require('firebase-admin/auth');
  return getAuth(obtenerAppAdmin());
}

function obtenerFirestore() {
  const { getFirestore } = require('firebase-admin/firestore');
  return getFirestore(obtenerAppAdmin());
}

/** FCM para los avisos de alertas (rol «Firebase Cloud Messaging API Admin»). */
function obtenerMessaging() {
  const { getMessaging } = require('firebase-admin/messaging');
  return getMessaging(obtenerAppAdmin());
}

module.exports = {
  credencialDesdeEntorno,
  crearAppAdmin,
  obtenerAppAdmin,
  obtenerAuth,
  obtenerFirestore,
  obtenerMessaging,
};
