// apps/api/test/despliegue.test.js
// El contenedor de la API comparte servidor con otro proyecto. Estas pruebas
// leen el Dockerfile y el Compose como texto y fallan si alguien publica un
// puerto, corre como root o mete secretos en la imagen.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const API = path.join(__dirname, '..');
const leer = (ruta) => fs.readFileSync(path.join(API, ruta), 'utf8').replace(/\r\n/g, '\n');

test('Dockerfile: imagen fijada por digest, sin root y con chequeo de salud', () => {
  const docker = leer('Dockerfile');
  assert.match(docker, /^FROM node:22-alpine@sha256:[0-9a-f]{64}$/m);
  assert.match(docker, /^USER node$/m);
  assert.match(docker, /npm ci --omit=dev/);
  assert.match(docker, /^HEALTHCHECK [^]*?CMD [^\n]*\/api\/salud/m);
  // Solo entra el código: nada de .env, pruebas ni llaves.
  assert.doesNotMatch(docker, /COPY \. /);
});

test('.dockerignore deja fuera secretos, pruebas y dependencias locales', () => {
  const ignorados = leer('.dockerignore').split('\n');
  for (const patron of ['.env', '.env.*', 'despliegue/', 'node_modules/', 'test/', 'secretos/']) {
    assert.ok(ignorados.includes(patron), `falta ${patron}`);
  }
});

test('Compose: sin puertos publicados y con el contenedor encerrado', () => {
  const compose = leer('despliegue/docker-compose.yml');
  // Docker se salta el firewall del servidor: solo Caddy publica 80/443.
  assert.doesNotMatch(compose, /^\s*ports:/m);
  assert.match(compose, /^\s*read_only: true$/m);
  assert.match(compose, /^\s*cap_drop: \[ALL\]$/m);
  assert.match(compose, /no-new-privileges:true/);
  assert.match(compose, /^\s*mem_limit: /m);
  assert.match(compose, /^\s*NODE_ENV: production$/m);
  assert.match(compose, /^\s*TRUST_PROXY: "1"$/m);
  // La llave llega como archivo de solo lectura, nunca como variable.
  assert.match(compose, /FIREBASE_SERVICE_ACCOUNT_FILE: \/run\/secrets\/firebase/);
  assert.doesNotMatch(compose, /FIREBASE_SERVICE_ACCOUNT_JSON/);
  assert.match(compose, /\.\/datos:\/datos:ro/);
});

test('git ignora la llave, el .env y los datos del servidor', () => {
  const gitignore = fs
    .readFileSync(path.join(API, '../../.gitignore'), 'utf8')
    .replace(/\r\n/g, '\n')
    .split('\n');
  for (const patron of ['apps/api/despliegue/secretos/', 'apps/api/despliegue/datos/']) {
    assert.ok(gitignore.includes(patron), `falta ${patron}`);
  }
});
