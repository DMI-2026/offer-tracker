// apps/api/test/firebaseAdmin.test.js
// firebase-admin 14 solo expone la API modular (initializeApp, cert, getAuth,
// getFirestore); la de espacio de nombres (admin.credential, admin.auth) ya no
// existe. Estas pruebas usan el SDK real con una cuenta de servicio falsa
// generada aquí: no hay red ni llaves del proyecto.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');

function cuentaDeServicioFalsa() {
  const { privateKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
  return JSON.stringify({
    type: 'service_account',
    project_id: 'proyecto-de-prueba',
    private_key_id: 'llave-de-prueba',
    private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
    client_email: 'prueba@proyecto-de-prueba.iam.gserviceaccount.com',
    client_id: '1',
  });
}

process.env.FIREBASE_SERVICE_ACCOUNT_JSON = cuentaDeServicioFalsa();

const { getFirestore } = require('firebase-admin/firestore');
const {
  obtenerAppAdmin,
  obtenerAuth,
  obtenerFirestore,
} = require('../src/firebaseAdmin');
const { obtenerAdminAuth } = require('../src/servicios/autenticacionServicio');

test('la verificación de tokens se configura con firebase-admin 14', () => {
  const auth = obtenerAdminAuth();
  assert.equal(typeof auth.verifyIdToken, 'function');
  assert.equal(typeof auth.revokeRefreshTokens, 'function');
});

test('auth y Firestore comparten una sola app aunque se pidan varias veces', () => {
  const auth = obtenerAuth();
  const db = obtenerFirestore();
  assert.equal(obtenerAuth(), auth);
  assert.equal(obtenerFirestore(), db);
  assert.equal(auth.app, obtenerAppAdmin());
  assert.equal(getFirestore(obtenerAppAdmin()), db);
  assert.equal(obtenerAdminAuth(), auth);
});

test('sin credencial o con una inválida responde con código CONFIG', () => {
  const { crearAppAdmin } = require('../src/firebaseAdmin');
  assert.throws(() => crearAppAdmin(''), (e) => e.codigo === 'CONFIG');
  assert.throws(() => crearAppAdmin('{no es json'), (e) => e.codigo === 'CONFIG');
});
