// apps/api/test/firebaseCredencial.test.js
// De dónde sale la cuenta de servicio: FIREBASE_SERVICE_ACCOUNT_FILE (archivo
// montado de solo lectura, p. ej. un secreto de Docker) o
// FIREBASE_SERVICE_ACCOUNT_JSON (el JSON en la variable). El archivo evita que
// la llave aparezca en `docker inspect` o en el entorno del proceso.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const { credencialDesdeEntorno } = require('../src/firebaseAdmin');

function archivoTemporal(contenido) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'caza-credencial-'));
  const ruta = path.join(dir, 'firebase.json');
  fs.writeFileSync(ruta, contenido);
  return ruta;
}

test('lee la cuenta de servicio desde FIREBASE_SERVICE_ACCOUNT_FILE', () => {
  const ruta = archivoTemporal('{"type":"service_account"}\n');
  assert.equal(
    credencialDesdeEntorno({ FIREBASE_SERVICE_ACCOUNT_FILE: ruta }),
    '{"type":"service_account"}\n'
  );
});

test('sin archivo usa FIREBASE_SERVICE_ACCOUNT_JSON como antes', () => {
  assert.equal(credencialDesdeEntorno({ FIREBASE_SERVICE_ACCOUNT_JSON: '{"a":1}' }), '{"a":1}');
  assert.equal(credencialDesdeEntorno({}), '');
});

test('un archivo que no existe falla con CONFIG y sin mostrar la ruta', () => {
  assert.throws(
    () => credencialDesdeEntorno({ FIREBASE_SERVICE_ACCOUNT_FILE: '/no/existe/firebase.json' }),
    (e) => e.codigo === 'CONFIG' && !e.message.includes('/no/existe')
  );
});

test('definir las dos variables es ambiguo y falla con CONFIG', () => {
  const ruta = archivoTemporal('{}');
  assert.throws(
    () =>
      credencialDesdeEntorno({
        FIREBASE_SERVICE_ACCOUNT_FILE: ruta,
        FIREBASE_SERVICE_ACCOUNT_JSON: '{}',
      }),
    (e) => e.codigo === 'CONFIG'
  );
});
