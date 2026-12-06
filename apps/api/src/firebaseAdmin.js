// apps/api/src/firebaseAdmin.js
// Una sola app de firebase-admin para todo el backend (S4). firebase-admin 14
// solo expone la API modular: initializeApp/cert, getAuth y getFirestore.
// La credencial se lee de FIREBASE_SERVICE_ACCOUNT_JSON (fuera del repositorio).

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

function obtenerAppAdmin() {
  if (!app) app = crearAppAdmin(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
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

module.exports = { crearAppAdmin, obtenerAppAdmin, obtenerAuth, obtenerFirestore };
