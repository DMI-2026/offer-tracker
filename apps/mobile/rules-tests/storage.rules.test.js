/* Pruebas de storage.rules (issue de integridad de archivos).
 *
 * Verifican lo que las reglas SÍ pueden comprobar: dueño, tamaño y el
 * contentType declarado. También documentan el hueco: las reglas no leen los
 * bytes, así que un contentType falso pasa; el cliente compensa validando la
 * firma real (magic bytes) antes de subir.
 *
 * Requiere el emulador de Storage:
 *   firebase emulators:exec --only storage --project offer-tracker-10c-rules-test \
 *     "npm --prefix rules-tests test"
 */
import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';
import { readFile } from 'node:fs/promises';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { getBytes, ref, uploadBytes } from 'firebase/storage';

const projectId = 'offer-tracker-10c-rules-test';
let ambiente;

before(async () => {
  ambiente = await initializeTestEnvironment({
    projectId,
    storage: {
      rules: await readFile(new URL('../storage.rules', import.meta.url), 'utf8'),
    },
  });
});

beforeEach(async () => {
  await ambiente.clearStorage();
});

after(async () => {
  await ambiente.cleanup();
});

function bytes(cantidad = 16) {
  return new Uint8Array(cantidad).fill(0x41);
}

function ruta(uid, archivo = 'reporte.jpg') {
  return `fotos/${uid}/${archivo}`;
}

test('el dueño sube una imagen JPEG pequeña y puede leerla', async () => {
  const storage = ambiente.authenticatedContext('usuario-1').storage();
  const referencia = ref(storage, ruta('usuario-1'));

  await assertSucceeds(
    uploadBytes(referencia, bytes(), { contentType: 'image/jpeg' }),
  );
  await assertSucceeds(getBytes(referencia));
});

test('rechaza archivos de más de 5 MB', async () => {
  const storage = ambiente.authenticatedContext('usuario-1').storage();
  await assertFails(
    uploadBytes(ref(storage, ruta('usuario-1', 'grande.jpg')), bytes(5 * 1024 * 1024 + 1), {
      contentType: 'image/jpeg',
    }),
  );
});

test('rechaza un contentType que no es imagen', async () => {
  const storage = ambiente.authenticatedContext('usuario-1').storage();
  await assertFails(
    uploadBytes(ref(storage, ruta('usuario-1', 'documento.jpg')), bytes(), {
      contentType: 'text/html',
    }),
  );
});

test('otro usuario no puede escribir ni leer en la carpeta ajena', async () => {
  const storage = ambiente.authenticatedContext('usuario-1').storage();
  await assertSucceeds(
    uploadBytes(ref(storage, ruta('usuario-1')), bytes(), {
      contentType: 'image/jpeg',
    }),
  );

  const ajeno = ambiente.authenticatedContext('usuario-2').storage();
  await assertFails(
    uploadBytes(ref(ajeno, ruta('usuario-1', 'intruso.jpg')), bytes(), {
      contentType: 'image/jpeg',
    }),
  );
  await assertFails(getBytes(ref(ajeno, ruta('usuario-1'))));
});

test('una sesión anónima no puede subir', async () => {
  const storage = ambiente.unauthenticatedContext().storage();
  await assertFails(
    uploadBytes(ref(storage, ruta('anonimo')), bytes(), {
      contentType: 'image/jpeg',
    }),
  );
});

test('hueco documentado: bytes arbitrarios con contentType image/jpeg pasan', async () => {
  // Las reglas no pueden inspeccionar el contenido. Este HTML declara ser
  // image/jpeg y pasa; por eso la app valida la firma real antes de subir.
  const storage = ambiente.authenticatedContext('usuario-1').storage();
  const html = new TextEncoder().encode('<html><script>alert(1)</script></html>');

  await assertSucceeds(
    uploadBytes(ref(storage, ruta('usuario-1', 'falso.jpg')), html, {
      contentType: 'image/jpeg',
    }),
  );
});
