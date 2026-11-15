import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc } from 'firebase/firestore';

const projectId = 'offer-tracker-10c-rules-test';
let ambiente;

before(async () => {
  ambiente = await initializeTestEnvironment({ projectId });
});

beforeEach(async () => {
  await ambiente.clearFirestore();
});

after(async () => {
  await ambiente.cleanup();
});

function ofertaValida() {
  return {
    producto: 'Audífonos Bluetooth',
    tienda: 'Tienda de prueba',
    precio_centavos: 49900,
    moneda: 'MXN',
    activa: true,
  };
}

test('una cuenta normal lee ofertas pero no puede escribirlas', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'ofertas/oferta-1'), ofertaValida()),
  );

  const db = ambiente.authenticatedContext('usuario-normal').firestore();
  await assertSucceeds(getDoc(doc(db, 'ofertas/oferta-1')));
  await assertFails(setDoc(doc(db, 'ofertas/oferta-2'), ofertaValida()));
});

test('una cuenta de editores crea ofertas válidas', async () => {
  await ambiente.withSecurityRulesDisabled((contexto) =>
    setDoc(doc(contexto.firestore(), 'editores/editor-1'), { activo: true }),
  );

  const db = ambiente.authenticatedContext('editor-1').firestore();
  await assertSucceeds(setDoc(doc(db, 'ofertas/oferta-1'), ofertaValida()));
});

test('nadie puede borrar ofertas, ni siquiera un editor', async () => {
  await ambiente.withSecurityRulesDisabled(async (contexto) => {
    const db = contexto.firestore();
    await setDoc(doc(db, 'editores/editor-1'), { activo: true });
    await setDoc(doc(db, 'ofertas/oferta-1'), ofertaValida());
  });

  const db = ambiente.authenticatedContext('editor-1').firestore();
  await assertFails(deleteDoc(doc(db, 'ofertas/oferta-1')));
});

test('el perfil propio admite solo correo y nombre', async () => {
  const db = ambiente.authenticatedContext('usuario-1').firestore();
  const perfil = doc(db, 'usuarios/usuario-1');

  await assertSucceeds(
    setDoc(perfil, { correo: 'jose@utez.edu.mx', nombre: 'José Eduardo' }),
  );
  await assertFails(
    setDoc(perfil, {
      correo: 'jose@utez.edu.mx',
      nombre: 'José Eduardo',
      rol: 'admin',
    }),
  );
  assert.equal((await getDoc(perfil)).data().nombre, 'José Eduardo');
});
