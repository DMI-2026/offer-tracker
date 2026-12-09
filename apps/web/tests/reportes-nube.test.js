// apps/web/tests/reportes-nube.test.js
// #116: ranuras {uid}_N de los reportes (tope de 100 por usuario, como exigen
// las reglas de Firestore), foto reducida en la nube (fotos/{id}) y «Ver foto».
// js/app/reporte.js y js/capacidades.js en un contexto aislado, con una nube
// falsa en memoria: no se llama a ningún servicio real.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const leer = (relativo) => fs.readFileSync(path.join(__dirname, '..', relativo), 'utf8');
const UID = 'usuarioABC123';
const FOTO = 'QUJD'.repeat(100); // base64 de un JPEG de mentira

/** Nube falsa en memoria con la misma interfaz que js/nube.js. */
function crearNube({ uid = UID, existentes = [], fallar = {} } = {}) {
  const docs = { reportes: {}, fotos: {} };
  for (const id of existentes) docs.reportes[id] = { uid };
  const llamadas = [];
  const nube = {
    docs,
    llamadas,
    disponible: () => true,
    uid: async () => uid,
    listar: async (coleccion) => {
      llamadas.push(['listar', coleccion]);
      if (fallar.listar) return null;
      return Object.keys(docs[coleccion]).map((id) => ({ id, ...docs[coleccion][id] }));
    },
    leer: async (coleccion, id) => {
      llamadas.push(['leer', coleccion, id]);
      return docs[coleccion][id] ? { id, ...docs[coleccion][id] } : null;
    },
    guardar: async (coleccion, id, datos) => {
      llamadas.push(['guardar', coleccion, id]);
      if (fallar[coleccion]) return null;
      docs[coleccion][id] = { uid, ...datos };
      return { id, ...docs[coleccion][id] };
    },
    borrar: async (coleccion, id) => {
      llamadas.push(['borrar', coleccion, id]);
      if (fallar.borrar) return false;
      delete docs[coleccion][id];
      return true;
    },
  };
  return nube;
}

/** Carga reporte.js con un App mínimo. `cupo` simula la cuota del navegador. */
function cargar({ nube = crearNube(), sesion = { uid: UID }, cupo = true } = {}) {
  const avisos = [];
  const agregados = [];
  const cuerpo = {
    style: {},
    appendChild: (el) => agregados.push(el),
  };
  const documento = {
    body: cuerpo,
    createElement: () => ({
      innerHTML: '',
      style: {},
      className: '',
      id: '',
      parentElement: null,
      querySelector: () => ({ addEventListener() {}, hidden: false }),
      setAttribute() {},
    }),
    querySelector: () => null,
  };
  const App = {
    $: () => null,
    esc: (t) => String(t == null ? '' : t).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;'),
    avisar: (t) => avisos.push(t),
    persistir: () => cupo !== false && (typeof cupo !== 'function' || cupo(App.estado)),
    estado: { sesion, reportes: [] },
    Util: {},
    Estado: {},
    Iconos: { pintar() {} },
    Datos: { TIENDAS: {} },
  };
  const contexto = {
    console,
    Date,
    Math,
    JSON,
    Promise,
    window: null,
    document: documento,
    CazaApp: App,
    CazaNube: nube,
    CazaCapacidades: { zonas: ['Centro'], foto: {} },
  };
  contexto.window = contexto;
  contexto.globalThis = contexto;
  vm.createContext(contexto);
  vm.runInContext(`(function () {\n${leer('js/app/reporte.js')}\n}).call(globalThis);`, contexto, {
    filename: 'js/app/reporte.js',
  });
  return { App, nube, avisos, agregados, contexto };
}

function nuevoReporte(extra = {}) {
  return {
    id: 'rviejo1',
    producto: 'Audífonos',
    tienda: 'Amazon',
    precio_centavos: 129900,
    descripcion: '',
    zona: 'Centro',
    creado: '2026-12-09T10:00:00.000Z',
    pendiente: false,
    ...extra,
  };
}

const foto = (datos = FOTO) => ({ dataUrl: 'data:image/jpeg;base64,' + datos, datos, ancho: 800, alto: 600, bytes: 300 });

describe('#116: ranuras {uid}_N', () => {
  test('la primera ranura libre es {uid}_0 y se salta las ocupadas', () => {
    const { App } = cargar();
    assert.equal(App.ranuraLibre(UID, []), `${UID}_0`);
    assert.equal(App.ranuraLibre(UID, [`${UID}_0`, `${UID}_1`]), `${UID}_2`);
  });

  test('reutiliza el hueco intermedio que dejó un reporte borrado', () => {
    const { App } = cargar();
    const ids = [`${UID}_0`, `${UID}_1`, `${UID}_3`, `${UID}_4`];
    assert.equal(App.ranuraLibre(UID, ids), `${UID}_2`);
  });

  test('con las 100 ranuras ocupadas no hay ranura', () => {
    const { App } = cargar();
    const ids = Array.from({ length: 100 }, (_, n) => `${UID}_${n}`);
    assert.equal(App.ranuraLibre(UID, ids), null);
    assert.equal(App.ranuraLibre(UID, ids.slice(0, 99)), `${UID}_99`);
  });

  test('ignora ids que no son de ranura (viejos, de otro uid o fuera de 0 a 99)', () => {
    const { App } = cargar();
    const ids = ['rabc123', 'otroUid_0', `${UID}_100`, `${UID}_07`, `${UID}_x`];
    assert.equal(App.ranuraLibre(UID, ids), `${UID}_0`);
  });
});

describe('#116: guardar un reporte con sesión', () => {
  test('usa la primera ranura libre de la nube, no un id aleatorio', async () => {
    const nube = crearNube({ existentes: [`${UID}_0`, `${UID}_2`] });
    const { App } = cargar({ nube });
    const r = await App.guardarReporte(nuevoReporte(), null);
    assert.equal(r.destino, 'nube');
    assert.equal(App.estado.reportes[0].id, `${UID}_1`);
    assert.ok(nube.docs.reportes[`${UID}_1`]);
    assert.equal(App.estado.reportes[0].pendiente, false);
  });

  test('con 100 reportes avisa del máximo y no guarda nada', async () => {
    const nube = crearNube({ existentes: Array.from({ length: 100 }, (_, n) => `${UID}_${n}`) });
    const { App } = cargar({ nube });
    const r = await App.guardarReporte(nuevoReporte(), null);
    assert.equal(r.destino, 'lleno');
    assert.equal(r.mensaje, 'Llegaste al máximo de 100 reportes; borra alguno.');
    assert.equal(App.estado.reportes.length, 0);
    assert.equal(nube.llamadas.filter((l) => l[0] === 'guardar').length, 0);
  });

  test('si la nube no responde queda pendiente en el navegador', async () => {
    const nube = crearNube({ fallar: { listar: true } });
    const { App } = cargar({ nube });
    const r = await App.guardarReporte(nuevoReporte(), null);
    assert.equal(r.destino, 'local');
    assert.equal(App.estado.reportes[0].pendiente, true);
    assert.match(r.mensaje, /No se pudo subir/);
  });

  test('sin sesión se guarda en el navegador con id local', async () => {
    const { App, nube } = cargar({ sesion: null });
    const r = await App.guardarReporte(nuevoReporte({ id: 'rlocal9' }), null);
    assert.equal(r.destino, 'local');
    assert.equal(App.estado.reportes[0].id, 'rlocal9');
    assert.equal(nube.llamadas.length, 0);
    assert.match(r.mensaje, /Inicia sesión/);
  });
});

describe('#116: foto en la nube (fotos/{id})', () => {
  test('el reporte se crea primero y la foto lleva exactamente uid, datos, tipo y creado', async () => {
    const { App, nube } = cargar();
    const r = await App.guardarReporte(nuevoReporte(), foto());
    assert.equal(r.destino, 'nube');
    assert.equal(r.foto, 'subida');
    const id = `${UID}_0`;
    const orden = nube.llamadas.filter((l) => l[0] === 'guardar').map((l) => l[1]);
    assert.deepEqual(orden.slice(0, 2), ['reportes', 'fotos']);
    const doc = nube.docs.fotos[id];
    assert.deepEqual(Object.keys(doc).sort(), ['creado', 'datos', 'tipo', 'uid']);
    assert.equal(doc.uid, UID);
    assert.equal(doc.tipo, 'image/jpeg');
    assert.equal(doc.datos, FOTO);
    assert.doesNotMatch(doc.datos, /^data:/);
    assert.match(doc.creado, /^\d{4}-\d{2}-\d{2}T.*Z$/);
    assert.equal(nube.docs.reportes[id].con_foto, true);
    assert.equal(App.estado.reportes[0].con_foto, true);
    assert.equal(App.estado.reportes[0].foto, undefined);
  });

  test('un reporte sin foto no manda con_foto y no sube nada a fotos', async () => {
    const { App, nube } = cargar();
    await App.guardarReporte(nuevoReporte(), null);
    assert.equal('con_foto' in nube.docs.reportes[`${UID}_0`], false);
    assert.deepEqual(Object.keys(nube.docs.fotos), []);
  });

  test('si la foto falla el reporte se conserva sin foto y se avisa', async () => {
    const nube = crearNube({ fallar: { fotos: true } });
    const { App } = cargar({ nube });
    const r = await App.guardarReporte(nuevoReporte(), foto());
    assert.equal(r.destino, 'nube');
    assert.equal(r.foto, 'fallo');
    assert.equal(r.mensaje, 'Guardamos el reporte, pero la foto no se pudo subir.');
    assert.ok(nube.docs.reportes[`${UID}_0`]);
    assert.equal('con_foto' in nube.docs.reportes[`${UID}_0`], false);
    assert.equal(App.estado.reportes[0].con_foto, undefined);
    assert.equal(App.estado.reportes[0].pendiente, false);
  });

  test('no sube una foto que excede el tope del contrato (450 000 de base64)', async () => {
    const { App, nube } = cargar();
    const r = await App.guardarReporte(nuevoReporte(), foto('A'.repeat(450004)));
    assert.equal(r.foto, 'fallo');
    assert.deepEqual(Object.keys(nube.docs.fotos), []);
  });

  test('sin sesión la foto se queda en el navegador con el reporte', async () => {
    const { App } = cargar({ sesion: null });
    const r = await App.guardarReporte(nuevoReporte({ id: 'rlocal9' }), foto());
    assert.equal(r.destino, 'local');
    assert.equal(App.estado.reportes[0].foto, FOTO);
  });

  test('si no cabe en el almacenamiento local guarda el reporte sin foto y avisa', async () => {
    // Rechaza cualquier escritura que lleve la foto grande.
    const { App } = cargar({ sesion: null, cupo: (estado) => !estado.reportes.some((r) => r.foto) });
    const r = await App.guardarReporte(nuevoReporte({ id: 'rlocal9' }), foto());
    assert.equal(r.destino, 'local');
    assert.equal(r.foto, 'sin-cupo');
    assert.equal(App.estado.reportes.length, 1);
    assert.equal(App.estado.reportes[0].foto, undefined);
    assert.match(r.mensaje, /sin la foto/);
  });
});

describe('#116: sincronizar pendientes', () => {
  test('un pendiente con id viejo recibe una ranura libre y actualiza su id local', async () => {
    const nube = crearNube({ existentes: [`${UID}_0`, `${UID}_1`] });
    const { App } = cargar({ nube });
    App.estado.reportes = [nuevoReporte({ id: 'rviejo1', pendiente: true })];
    const subidos = await App.sincronizarReportes();
    assert.equal(subidos, 1);
    assert.equal(App.estado.reportes[0].id, `${UID}_2`);
    assert.equal(App.estado.reportes[0].pendiente, false);
    assert.ok(nube.docs.reportes[`${UID}_2`]);
    assert.equal(nube.docs.reportes['rviejo1'], undefined);
  });

  test('varios pendientes reciben ranuras distintas', async () => {
    const nube = crearNube({ existentes: [`${UID}_1`] });
    const { App } = cargar({ nube });
    App.estado.reportes = [
      nuevoReporte({ id: 'ra', pendiente: true }),
      nuevoReporte({ id: 'rb', pendiente: true }),
      nuevoReporte({ id: 'rc', pendiente: true }),
    ];
    assert.equal(await App.sincronizarReportes(), 3);
    assert.deepEqual(
      App.estado.reportes.map((r) => r.id),
      [`${UID}_0`, `${UID}_2`, `${UID}_3`],
    );
  });

  test('un pendiente cuya ranura ya es suya y sigue libre la conserva', async () => {
    const { App } = cargar();
    App.estado.reportes = [nuevoReporte({ id: `${UID}_5`, pendiente: true })];
    await App.sincronizarReportes();
    assert.equal(App.estado.reportes[0].id, `${UID}_5`);
  });

  test('sube también la foto que quedó guardada en el navegador', async () => {
    const { App, nube } = cargar();
    App.estado.reportes = [nuevoReporte({ id: 'rviejo1', pendiente: true, foto: FOTO })];
    await App.sincronizarReportes();
    const id = `${UID}_0`;
    assert.equal(nube.docs.fotos[id].datos, FOTO);
    assert.equal(nube.docs.reportes[id].con_foto, true);
    assert.equal(App.estado.reportes[0].con_foto, true);
    assert.equal(App.estado.reportes[0].foto, undefined);
  });

  test('con 100 reportes en la nube no sube y lo dice', async () => {
    const nube = crearNube({ existentes: Array.from({ length: 100 }, (_, n) => `${UID}_${n}`) });
    const { App } = cargar({ nube });
    App.estado.reportes = [nuevoReporte({ pendiente: true })];
    assert.equal(await App.sincronizarReportes(), 0);
    assert.equal(App.estadoSync.lleno, true);
    assert.equal(App.estado.reportes[0].pendiente, true);
  });
});

describe('#116: borrar un reporte', () => {
  test('borra el reporte y su foto de la nube y lo quita de la lista local', async () => {
    const { App, nube } = cargar();
    await App.guardarReporte(nuevoReporte(), foto());
    const id = App.estado.reportes[0].id;
    const r = await App.borrarReporte(id);
    assert.equal(r.ok, true);
    assert.equal(nube.docs.reportes[id], undefined);
    assert.equal(nube.docs.fotos[id], undefined);
    assert.equal(App.estado.reportes.length, 0);
  });

  test('un reporte sin foto no toca fotos/', async () => {
    const { App, nube } = cargar();
    await App.guardarReporte(nuevoReporte(), null);
    await App.borrarReporte(App.estado.reportes[0].id);
    assert.equal(nube.llamadas.filter((l) => l[0] === 'borrar' && l[1] === 'fotos').length, 0);
  });

  test('si la foto no se puede borrar igual borra el reporte (mejor esfuerzo)', async () => {
    const { App, nube } = cargar();
    await App.guardarReporte(nuevoReporte(), foto());
    const id = App.estado.reportes[0].id;
    const original = nube.borrar;
    nube.borrar = async (coleccion, i) => (coleccion === 'fotos' ? false : original(coleccion, i));
    const r = await App.borrarReporte(id);
    assert.equal(r.ok, true);
    assert.equal(nube.docs.reportes[id], undefined);
    assert.equal(App.estado.reportes.length, 0);
  });

  test('si no se puede borrar de la nube conserva el reporte y avisa', async () => {
    const nube = crearNube({ fallar: { borrar: true } });
    const { App } = cargar({ nube });
    await App.guardarReporte(nuevoReporte(), null);
    const r = await App.borrarReporte(App.estado.reportes[0].id);
    assert.equal(r.ok, false);
    assert.equal(App.estado.reportes.length, 1);
  });

  test('un pendiente que nunca subió se borra solo del navegador', async () => {
    const { App, nube } = cargar();
    App.estado.reportes = [nuevoReporte({ id: 'rviejo1', pendiente: true })];
    const r = await App.borrarReporte('rviejo1');
    assert.equal(r.ok, true);
    assert.equal(App.estado.reportes.length, 0);
    assert.equal(nube.llamadas.length, 0);
  });
});

describe('#116: «Ver foto»', () => {
  test('lee fotos/{id} y muestra la imagen en un diálogo', async () => {
    const { App, nube, agregados } = cargar();
    await App.guardarReporte(nuevoReporte(), foto());
    const id = App.estado.reportes[0].id;
    const ok = await App.verFoto(id);
    assert.equal(ok, true);
    assert.ok(nube.llamadas.some((l) => l[0] === 'leer' && l[1] === 'fotos' && l[2] === id));
    const dialogo = agregados[agregados.length - 1];
    assert.match(dialogo.innerHTML, /<img src="data:image\/jpeg;base64,QUJD/);
    assert.match(dialogo.innerHTML, /role="dialog"/);
  });

  test('si la foto no está en la nube avisa y no abre el diálogo', async () => {
    const { App, agregados, avisos } = cargar();
    App.estado.reportes = [nuevoReporte({ id: `${UID}_4`, con_foto: true })];
    const ok = await App.verFoto(`${UID}_4`);
    assert.equal(ok, false);
    assert.equal(agregados.length, 0);
    assert.match(avisos[avisos.length - 1], /No se pudo abrir la foto/);
  });

  test('rechaza datos que no parecen base64 de un JPEG (nada de HTML en el src)', async () => {
    const nube = crearNube();
    nube.docs.fotos[`${UID}_4`] = { uid: UID, datos: '"><script>x</script>', tipo: 'image/jpeg', creado: 'x' };
    const { App, agregados } = cargar({ nube });
    App.estado.reportes = [nuevoReporte({ id: `${UID}_4`, con_foto: true })];
    assert.equal(await App.verFoto(`${UID}_4`), false);
    assert.equal(agregados.length, 0);
  });

  test('un reporte con foto solo local la muestra sin pedir nada a la nube', async () => {
    const { App, nube, agregados } = cargar({ sesion: null });
    App.estado.reportes = [nuevoReporte({ id: 'rlocal9', foto: FOTO })];
    assert.equal(await App.verFoto('rlocal9'), true);
    assert.equal(nube.llamadas.length, 0);
    assert.match(agregados[0].innerHTML, /data:image\/jpeg;base64,QUJD/);
  });
});

describe('#116: la lista de reportes de Cuenta', () => {
  test('ofrece «Ver foto» solo si el reporte tiene foto y «Borrar» siempre', () => {
    const { App } = cargar();
    App.estado.reportes = [
      nuevoReporte({ id: `${UID}_0`, con_foto: true }),
      nuevoReporte({ id: `${UID}_1` }),
    ];
    const html = App.htmlListaReportes();
    assert.equal((html.match(/data-ver-foto="/g) || []).length, 1);
    assert.match(html, new RegExp(`data-ver-foto="${UID}_0"`));
    assert.equal((html.match(/data-borrar-reporte="/g) || []).length, 2);
  });
});

describe('#116: foto reducida en js/capacidades.js', () => {
  const Cap = require('../js/capacidades.js');
  const jpeg = (bytes) => 'data:image/jpeg;base64,' + 'A'.repeat(Math.ceil((bytes * 4) / 3 / 4) * 4);

  test('usa la primera calidad (0.6) si ya cabe en 300 000 bytes', () => {
    const calidades = [];
    const r = Cap.foto.ajustarPeso((q) => {
      calidades.push(q);
      return jpeg(100000);
    });
    assert.deepEqual(calidades, [0.6]);
    assert.ok(r.bytes <= 300000);
    assert.doesNotMatch(r.datos, /^data:/);
  });

  test('si pesa demasiado baja la calidad a 0.5 y luego a 0.4', () => {
    const calidades = [];
    const r = Cap.foto.ajustarPeso((q) => {
      calidades.push(q);
      return jpeg(q > 0.45 ? 320000 : 250000);
    });
    assert.deepEqual(calidades, [0.6, 0.5, 0.4]);
    assert.equal(r.calidad, 0.4);
  });

  test('si aun con 0.4 pesa más de 300 000 bytes la rechaza con el mensaje', () => {
    assert.throws(
      () => Cap.foto.ajustarPeso(() => jpeg(320000)),
      { message: 'La foto pesa demasiado; acércate más o elige otra' },
    );
  });

  test('el JPEG final en base64 cabe en el tope de 450 000 caracteres', () => {
    const r = Cap.foto.ajustarPeso(() => jpeg(300000));
    assert.ok(r.datos.length <= 450000);
    assert.equal(Cap.foto.MAX_BYTES, 300000);
  });

  test('si el navegador no produce JPEG lo rechaza', () => {
    assert.throws(() => Cap.foto.ajustarPeso(() => 'data:image/png;base64,AAAA'), /no pudo preparar la foto/);
  });
});

describe('#116: js/nube.js', () => {
  function cargarNube(respuestas) {
    const pedidas = [];
    const contexto = {
      console,
      JSON,
      Promise,
      encodeURIComponent,
      setTimeout: () => 1,
      AbortController: undefined,
      CAZA_FIREBASE: { projectId: 'demo', apiKey: 'k' },
      CazaAuth: { sesionValida: async () => ({ uid: UID, idToken: 't' }) },
      fetch: async (url, op) => {
        pedidas.push({ url, op });
        return respuestas(url, op);
      },
    };
    contexto.window = contexto;
    contexto.globalThis = contexto;
    vm.createContext(contexto);
    vm.runInContext(leer('js/nube.js'), contexto);
    return { Nube: contexto.CazaNube, pedidas };
  }

  test('leer pide el documento por id y devuelve sus campos', async () => {
    const { Nube, pedidas } = cargarNube(() => ({
      ok: true,
      status: 200,
      json: async () => ({
        name: `projects/demo/databases/(default)/documents/fotos/${UID}_3`,
        fields: { uid: { stringValue: UID }, datos: { stringValue: 'QUJD' }, tipo: { stringValue: 'image/jpeg' } },
      }),
    }));
    const doc = await Nube.leer('fotos', `${UID}_3`);
    assert.match(pedidas[0].url, new RegExp(`/documents/fotos/${UID}_3$`));
    assert.equal(pedidas[0].op.method, 'GET');
    assert.equal(doc.id, `${UID}_3`);
    assert.equal(doc.datos, 'QUJD');
  });

  test('leer devuelve null si no existe (404) o falla la red', async () => {
    const a = cargarNube(() => ({ ok: false, status: 404, text: async () => '' }));
    assert.equal(await a.Nube.leer('fotos', 'x'), null);
    const b = cargarNube(() => {
      throw new Error('sin red');
    });
    assert.equal(await b.Nube.leer('fotos', 'x'), null);
  });

  test('uid devuelve el uid de la sesión vigente', async () => {
    const { Nube } = cargarNube(() => ({ ok: true, status: 200, json: async () => ({}) }));
    assert.equal(await Nube.uid(), UID);
  });

  test('guardar manda el uid de la sesión primero y solo los campos dados', async () => {
    const { Nube, pedidas } = cargarNube(() => ({
      ok: true,
      status: 200,
      json: async () => ({ name: 'projects/demo/databases/(default)/documents/fotos/x', fields: {} }),
    }));
    await Nube.guardar('fotos', 'x', { datos: 'QUJD', tipo: 'image/jpeg', creado: '2026-12-09T00:00:00.000Z' });
    const campos = JSON.parse(pedidas[0].op.body).fields;
    assert.deepEqual(Object.keys(campos), ['uid', 'datos', 'tipo', 'creado']);
    assert.equal(campos.uid.stringValue, UID);
  });
});
