// apps/api/test/entorno.test.js
// Las variables que lee el código están documentadas: .env.example (desarrollo)
// las lista todas y arranca tal cual; las que aplican en producción están en
// el Compose del servidor o en despliegue/.env.example (D-11).
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const dotenv = require('dotenv');
const { validarEntorno } = require('../src/seguridad');

const API = path.join(__dirname, '..');
const RAIZ = path.join(API, '../..');
const leer = (ruta) => fs.readFileSync(path.join(API, ruta), 'utf8').replace(/\r\n/g, '\n');

// Solo de desarrollo: no aplican en el servidor (motivo al lado).
const SOLO_DESARROLLO = {
  ALERTAS_JSON: 'modo local de alertas; producción usa Firestore',
  FIREBASE_SERVICE_ACCOUNT_JSON: 'producción usa FIREBASE_SERVICE_ACCOUNT_FILE',
  PRECIOS_API_URL: 'modo generico; producción usa promodescuentos',
  PRECIOS_API_KEY: 'modo generico; producción usa promodescuentos',
  PRECIOS_TIMEOUT_MS: 'modo generico; producción usa promodescuentos',
  PRECIOS_CACHE_TTL_MS: 'modo generico; producción usa promodescuentos',
};

function variablesDelCodigo() {
  const variables = new Set();
  const recorrer = (dir) => {
    for (const nombre of fs.readdirSync(dir)) {
      const ruta = path.join(dir, nombre);
      if (fs.statSync(ruta).isDirectory()) recorrer(ruta);
      else if (nombre.endsWith('.js')) {
        const codigo = fs.readFileSync(ruta, 'utf8');
        // process.env.X y env.X (funciones que reciben env = process.env).
        for (const [, variable] of codigo.matchAll(/\benv\.([A-Z][A-Z0-9_]*)/g)) {
          variables.add(variable);
        }
      }
    }
  };
  recorrer(path.join(API, 'src'));
  return variables;
}

const ejemplo = () => dotenv.parse(leer('.env.example'));

describe('.env.example', () => {
  test('documenta cada variable que lee src/', () => {
    const documentadas = ejemplo();
    const variables = variablesDelCodigo();
    assert.ok(variables.has('HISTORIAL_JSON'), 'se esperaba HISTORIAL_JSON en el código');
    for (const variable of variables) {
      assert.ok(variable in documentadas, `.env.example no documenta ${variable}`);
    }
  });

  test('no lista variables que el código ya no lee (API_BASE_URL es de Flutter)', () => {
    const variables = variablesDelCodigo();
    for (const variable of Object.keys(ejemplo())) {
      assert.ok(variables.has(variable), `.env.example lista ${variable}, que src/ no lee`);
    }
    assert.ok(!('API_BASE_URL' in ejemplo()));
  });

  test('copiado tal cual arranca en desarrollo', () => {
    const env = ejemplo();
    assert.equal(env.NODE_ENV, 'development');
    assert.equal(env.ALERTAS_DB, '', 'ALERTAS_DB vacía = alertas en memoria');
    assert.equal(env.FIREBASE_SERVICE_ACCOUNT_JSON, '');
    assert.equal(env.FIREBASE_SERVICE_ACCOUNT_FILE, '');
    assert.doesNotThrow(() => validarEntorno(env));
  });
});

describe('producción (Compose y despliegue/.env.example)', () => {
  test('cada variable de producción está en el Compose o en despliegue/.env.example', () => {
    const compose = leer('despliegue/docker-compose.yml');
    const envServidor = leer('despliegue/.env.example');
    for (const variable of variablesDelCodigo()) {
      if (variable in SOLO_DESARROLLO) continue;
      const enCompose = new RegExp(`^\\s+${variable}:`, 'm').test(compose);
      const enEnv = new RegExp(`^#?\\s*${variable}=`, 'm').test(envServidor);
      assert.ok(enCompose || enEnv, `producción no define ${variable}`);
    }
  });
});

test('la documentación de la API ya no menciona Render ni Heroku (D-11)', () => {
  const archivos = ['README.md', '.env.example', 'src/seguridad.js'].map((r) => [r, leer(r)]);
  archivos.push(['SECURITY.md', fs.readFileSync(path.join(RAIZ, 'SECURITY.md'), 'utf8')]);
  for (const [ruta, texto] of archivos) {
    assert.doesNotMatch(texto, /Render|Heroku/, ruta);
  }
});
