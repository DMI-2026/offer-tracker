// apps/api/test/despliegue.test.js
// El contenedor de la API comparte servidor con otro proyecto. Estas pruebas
// leen el Dockerfile y el Compose como texto y fallan si alguien publica un
// puerto, corre como root, mete secretos en la imagen o deja fuera un archivo
// que la API importa.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const API = path.join(__dirname, '..');
const RAIZ = path.join(API, '../..');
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

// El contexto de la imagen es la raíz del repositorio (la API usa la
// validación de apps/web). La lista blanca deja fuera .env, llaves y pruebas.
const lineasIgnore = () =>
  leer('Dockerfile.dockerignore')
    .split('\n')
    .filter((linea) => linea && !linea.startsWith('#'));

test('Dockerfile.dockerignore ignora todo salvo lo que la API necesita', () => {
  const lineas = lineasIgnore();
  assert.equal(lineas[0], '*');
  for (const linea of lineas.slice(1)) {
    assert.ok(linea.startsWith('!apps/'), `entrada inesperada: ${linea}`);
    assert.doesNotMatch(linea, /\.env|secretos|test|despliegue/);
  }
});

test('cada require fuera de apps/api/src está copiado en la imagen', () => {
  const src = path.join(API, 'src');
  const docker = leer('Dockerfile');
  const permitidos = lineasIgnore()
    .slice(1)
    .map((linea) => linea.slice(1));
  const externos = new Set();
  const recorrer = (dir) => {
    for (const nombre of fs.readdirSync(dir)) {
      const ruta = path.join(dir, nombre);
      if (fs.statSync(ruta).isDirectory()) {
        recorrer(ruta);
      } else if (nombre.endsWith('.js')) {
        const codigo = fs.readFileSync(ruta, 'utf8');
        for (const [, relativa] of codigo.matchAll(/require\(['"](\.[^'"]+)['"]\)/g)) {
          const destino = path.resolve(dir, relativa);
          if (!destino.startsWith(src + path.sep)) {
            externos.add(path.relative(RAIZ, destino).split(path.sep).join('/'));
          }
        }
      }
    }
  };
  recorrer(src);
  assert.ok(externos.size > 0, 'se esperaba al menos la validación compartida');
  for (const externo of externos) {
    assert.ok(docker.includes(`COPY ${externo} `), `el Dockerfile no copia ${externo}`);
    assert.ok(permitidos.includes(externo), `Dockerfile.dockerignore no permite ${externo}`);
  }
});

test('Compose: sin puertos publicados y con el contenedor encerrado', () => {
  const compose = leer('despliegue/docker-compose.yml');
  assert.match(compose, /context: \.\.\/\.\.\/\.\.\n\s*dockerfile: apps\/api\/Dockerfile/);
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
  // Avisos push de alertas: necesitan Firestore y el mismo ofertas.json.
  assert.match(compose, /^\s*AVISOS_ALERTAS: "1"$/m);
  assert.match(compose, /^\s*ALERTAS_DB: firestore$/m);
});

test('el historial real llega al contenedor igual que ofertas.json', () => {
  const compose = leer('despliegue/docker-compose.yml');
  assert.match(compose, /^\s*OFERTAS_JSON: \/datos\/ofertas\.json$/m);
  assert.match(compose, /^\s*HISTORIAL_JSON: \/datos\/historial\.json$/m);

  // Ambos se bajan de Pages, se validan (lista «ofertas» / objeto «series»)
  // y se mueven de forma atómica desde un temporal de la misma carpeta.
  const script = leer('despliegue/actualizar-ofertas.sh');
  assert.match(script, /^BASE="https:\/\/dmi-2026\.github\.io\/offer-tracker\/datos"$/m);
  assert.match(script, /^descargar ofertas\.json$/m);
  assert.match(script, /^descargar historial\.json$/m);
  assert.match(script, /isinstance\(datos\.get\("ofertas"\), list\)/);
  assert.match(script, /isinstance\(datos\.get\("series"\), dict\)/);
  assert.match(script, /mktemp "\$DESTINO\//);
  assert.match(script, /mv "\$tmp" "\$DESTINO\/\$archivo"/);
  assert.match(script, /--max-filesize/);
});

test('git ignora la llave, el .env y los datos del servidor', () => {
  const gitignore = fs
    .readFileSync(path.join(RAIZ, '.gitignore'), 'utf8')
    .replace(/\r\n/g, '\n')
    .split('\n');
  for (const patron of ['apps/api/despliegue/secretos/', 'apps/api/despliegue/datos/']) {
    assert.ok(gitignore.includes(patron), `falta ${patron}`);
  }
});
