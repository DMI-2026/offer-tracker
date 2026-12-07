// apps/api/test/avisosServicio.test.js
// Avisos push de las alertas de precio (D-05, A-03): la API compara las
// alertas activas con ofertas.json y manda el aviso por FCM. Firestore y
// messaging son dobles en memoria: ninguna prueba toca FCM real.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const {
  CANAL_ANDROID,
  coincide,
  evaluarAlertas,
  formatearPesos,
  programarAvisos,
} = require('../src/servicios/avisosServicio');

const AHORA = new Date('2026-12-07T12:00:00.000Z');
const TOKEN = 'token-de-dispositivo-de-prueba-0123456789';

function oferta(campos = {}) {
  return {
    id: 'r1-100',
    clave: '100',
    titulo: 'Audífonos Bluetooth Sony WH-1000XM5',
    tienda: 'Amazon',
    precioCentavos: 45000,
    moneda: 'MXN',
    enlace: 'https://www.promodescuentos.com/ofertas/audifonos-100',
    ...campos,
  };
}

function alerta(campos = {}) {
  return {
    uid: 'usuario-1',
    termino: 'audifonos sony',
    objetivo_centavos: 50000,
    activa: true,
    creado: '2026-12-01T10:00:00.000Z',
    ...campos,
  };
}

/** Firestore en memoria con las tres colecciones que usa el servicio. */
function crearDb({ alertas = {}, dispositivos = {}, avisos = {} } = {}) {
  const colecciones = {
    alertas: new Map(Object.entries(alertas)),
    dispositivos: new Map(Object.entries(dispositivos)),
    avisos: new Map(Object.entries(avisos)),
  };
  const consultas = [];
  const db = {
    colecciones,
    consultas,
    collection(nombre) {
      const mapa = colecciones[nombre];
      if (!mapa) throw new Error(`colección inesperada: ${nombre}`);
      return {
        where(campo, operador, valor) {
          let tope = Infinity;
          const consulta = {
            limit(n) {
              tope = n;
              return consulta;
            },
            async get() {
              consultas.push({ nombre, campo, operador, valor, tope });
              const docs = [...mapa.entries()]
                .filter(([, datos]) => operador === '==' && datos[campo] === valor)
                .slice(0, tope)
                .map(([id, datos]) => ({ id, data: () => datos }));
              return { docs };
            },
          };
          return consulta;
        },
        doc(id) {
          return {
            async get() {
              const datos = mapa.get(id);
              return { exists: datos !== undefined, data: () => datos };
            },
            async set(datos) {
              mapa.set(id, datos);
            },
            async delete() {
              mapa.delete(id);
            },
          };
        },
      };
    },
  };
  return db;
}

function crearMessaging({ fallar } = {}) {
  const enviados = [];
  return {
    enviados,
    async send(mensaje) {
      if (fallar) {
        const error = fallar(mensaje);
        if (error) throw error;
      }
      enviados.push(mensaje);
      return `projects/p/messages/${enviados.length}`;
    },
  };
}

function errorFcm(code) {
  const error = new Error(`detalle interno con ${TOKEN}`);
  error.code = code;
  return error;
}

async function correr(opciones) {
  const registros = [];
  const resultado = await evaluarAlertas({
    ahora: AHORA,
    registrar: (linea) => registros.push(linea),
    ...opciones,
  });
  return { resultado, registros };
}

describe('coincidencia de una alerta con una oferta', () => {
  test('todas las palabras del término, sin acentos ni mayúsculas', () => {
    assert.equal(coincide('Audífonos SONY', 'Audifonos bluetooth sony wh'), true);
    assert.equal(coincide('audifonos sony', 'Audífonos Bluetooth JBL'), false);
  });

  test('palabras completas: «pan» no coincide con «pantalla»; el plural sí', () => {
    assert.equal(coincide('pan', 'Pantalla Samsung 55'), false);
    assert.equal(coincide('audifono', 'Audífonos Sony'), true);
    assert.equal(coincide('television', 'Televisiones LG'), true);
  });

  test('ignora palabras de una letra y no coincide con un término vacío', () => {
    assert.equal(coincide('tv a', 'TV Hisense 50'), true);
    assert.equal(coincide('a', 'TV Hisense 50'), false);
    assert.equal(coincide('', 'TV Hisense 50'), false);
  });
});

test('formatea pesos con dos decimales y separador de miles', () => {
  assert.equal(formatearPesos(45000), '$450.00');
  assert.equal(formatearPesos(129405), '$1,294.05');
  assert.equal(formatearPesos(7), '$0.07');
});

describe('evaluarAlertas', () => {
  test('envía un aviso con la oferta más barata que llega al objetivo', async () => {
    const db = crearDb({
      alertas: { 'usuario-1_0': alerta() },
      dispositivos: { 'usuario-1': { token: TOKEN, plataforma: 'android' } },
    });
    const messaging = crearMessaging();
    const ofertas = [
      oferta({ clave: '101', precioCentavos: 48000, tienda: 'Liverpool' }),
      oferta({ clave: '102', precioCentavos: 44900, tienda: 'Amazon' }),
      oferta({ clave: '103', titulo: 'Bocina Sony', precioCentavos: 100 }),
    ];

    const { resultado, registros } = await correr({ db, messaging, ofertas });

    assert.equal(messaging.enviados.length, 1);
    const [mensaje] = messaging.enviados;
    assert.equal(mensaje.token, TOKEN);
    assert.deepEqual(mensaje.notification, {
      title: 'Bajó de precio: audifonos sony',
      body: 'Amazon: $449.00 (tu objetivo: $500.00)',
    });
    assert.deepEqual(mensaje.data, {
      alerta: 'usuario-1_0',
      enlace: 'https://www.promodescuentos.com/ofertas/audifonos-100',
    });
    assert.equal(mensaje.android.priority, 'high');
    assert.equal(mensaje.android.notification.channelId, CANAL_ANDROID);
    assert.equal(CANAL_ANDROID, 'avisos_precio');
    assert.deepEqual(db.colecciones.avisos.get('usuario-1_0'), {
      clave: '102',
      precio_centavos: 44900,
      enviado: AHORA.toISOString(),
    });
    assert.deepEqual(resultado, { evaluadas: 1, enviadas: 1, fallidas: 0 });
    // Los logs solo llevan conteos: ni uid, ni token, ni término.
    assert.deepEqual(registros, ['[avisos] evaluadas=1 enviadas=1 fallidas=0']);
  });

  test('solo lee alertas activas y con un tope por corrida', async () => {
    const db = crearDb({
      alertas: {
        'usuario-1_0': alerta(),
        'usuario-1_1': alerta({ activa: false }),
      },
      dispositivos: { 'usuario-1': { token: TOKEN } },
    });
    const messaging = crearMessaging();

    const { resultado } = await correr({ db, messaging, ofertas: [oferta()] });

    assert.deepEqual(db.consultas, [
      { nombre: 'alertas', campo: 'activa', operador: '==', valor: true, tope: 500 },
    ]);
    assert.equal(resultado.evaluadas, 1);
    assert.equal(messaging.enviados.length, 1);
  });

  test('no avisa si ninguna oferta coincide con el término', async () => {
    const db = crearDb({
      alertas: { 'usuario-1_0': alerta({ termino: 'monitor gamer' }) },
      dispositivos: { 'usuario-1': { token: TOKEN } },
    });
    const messaging = crearMessaging();

    const { resultado } = await correr({ db, messaging, ofertas: [oferta()] });

    assert.equal(messaging.enviados.length, 0);
    assert.equal(db.colecciones.avisos.size, 0);
    assert.deepEqual(resultado, { evaluadas: 1, enviadas: 0, fallidas: 0 });
  });

  test('no avisa si el precio está arriba del objetivo o en otra moneda', async () => {
    const db = crearDb({
      alertas: { 'usuario-1_0': alerta({ objetivo_centavos: 40000 }) },
      dispositivos: { 'usuario-1': { token: TOKEN } },
    });
    const messaging = crearMessaging();
    const ofertas = [
      oferta({ precioCentavos: 40001 }),
      oferta({ clave: '200', precioCentavos: 100, moneda: 'USD' }),
    ];

    await correr({ db, messaging, ofertas });

    assert.equal(messaging.enviados.length, 0);
  });

  test('un precio igual al objetivo sí avisa', async () => {
    const db = crearDb({
      alertas: { 'usuario-1_0': alerta({ objetivo_centavos: 45000 }) },
      dispositivos: { 'usuario-1': { token: TOKEN } },
    });
    const messaging = crearMessaging();

    await correr({ db, messaging, ofertas: [oferta({ precioCentavos: 45000 })] });

    assert.equal(messaging.enviados.length, 1);
  });

  test('omite el enlace si no es https y recorta un término largo', async () => {
    const termino = 'audifonos sony inalambricos con cancelacion de ruido activa';
    const db = crearDb({
      alertas: { 'usuario-1_0': alerta({ termino }) },
      dispositivos: { 'usuario-1': { token: TOKEN } },
    });
    const messaging = crearMessaging();
    const titulo = `Audífonos Sony inalámbricos con cancelación de ruido activa`;

    await correr({
      db,
      messaging,
      ofertas: [oferta({ titulo, enlace: 'http://inseguro.example/x' })],
    });

    const [mensaje] = messaging.enviados;
    assert.deepEqual(mensaje.data, { alerta: 'usuario-1_0' });
    assert.ok(mensaje.notification.title.length <= 'Bajó de precio: '.length + 40);
    assert.ok(mensaje.notification.title.endsWith('…'));
  });

  test('no repite el aviso de la misma oferta con precio igual o mayor', async () => {
    const db = crearDb({
      alertas: { 'usuario-1_0': alerta() },
      dispositivos: { 'usuario-1': { token: TOKEN } },
      avisos: {
        'usuario-1_0': {
          clave: '100',
          precio_centavos: 45000,
          enviado: '2026-12-05T12:00:00.000Z',
        },
      },
    });
    const messaging = crearMessaging();

    await correr({ db, messaging, ofertas: [oferta({ precioCentavos: 45000 })] });
    assert.equal(messaging.enviados.length, 0);

    // Si la misma oferta baja más, sí avisa (pasaron más de 12 h).
    await correr({ db, messaging, ofertas: [oferta({ precioCentavos: 43000 })] });
    assert.equal(messaging.enviados.length, 1);
    assert.equal(db.colecciones.avisos.get('usuario-1_0').precio_centavos, 43000);
  });

  test('como máximo un aviso por alerta cada 12 horas', async () => {
    const db = crearDb({
      alertas: { 'usuario-1_0': alerta() },
      dispositivos: { 'usuario-1': { token: TOKEN } },
      avisos: {
        'usuario-1_0': {
          clave: '999',
          precio_centavos: 49000,
          enviado: '2026-12-07T01:00:00.000Z',
        },
      },
    });
    const messaging = crearMessaging();

    // Otra oferta más barata, pero solo pasaron 11 h.
    await correr({ db, messaging, ofertas: [oferta()] });
    assert.equal(messaging.enviados.length, 0);

    await correr({
      db,
      messaging,
      ofertas: [oferta()],
      ahora: new Date('2026-12-07T13:00:00.000Z'),
    });
    assert.equal(messaging.enviados.length, 1);
  });

  test('sin dispositivo registrado no envía ni registra el aviso', async () => {
    const db = crearDb({ alertas: { 'usuario-1_0': alerta() } });
    const messaging = crearMessaging();

    const { resultado } = await correr({ db, messaging, ofertas: [oferta()] });

    assert.equal(messaging.enviados.length, 0);
    assert.equal(db.colecciones.avisos.size, 0);
    assert.deepEqual(resultado, { evaluadas: 1, enviadas: 0, fallidas: 0 });
  });

  for (const codigo of [
    'messaging/registration-token-not-registered',
    'messaging/invalid-registration-token',
    'messaging/invalid-argument',
  ]) {
    test(`un token inválido (${codigo}) borra el dispositivo`, async () => {
      const db = crearDb({
        alertas: { 'usuario-1_0': alerta(), 'usuario-1_1': alerta() },
        dispositivos: { 'usuario-1': { token: TOKEN } },
      });
      let intentos = 0;
      const messaging = crearMessaging({
        fallar: () => {
          intentos += 1;
          return errorFcm(codigo);
        },
      });

      const { resultado, registros } = await correr({
        db,
        messaging,
        ofertas: [oferta()],
      });

      assert.equal(db.colecciones.dispositivos.has('usuario-1'), false);
      assert.equal(db.colecciones.avisos.size, 0);
      // La segunda alerta del mismo usuario ya no intenta con el token borrado.
      assert.equal(intentos, 1);
      assert.deepEqual(resultado, { evaluadas: 2, enviadas: 0, fallidas: 1 });
      assert.ok(registros.every((linea) => !linea.includes(TOKEN)));
      assert.ok(registros.every((linea) => !linea.includes('usuario-1')));
    });
  }

  test('otro error de FCM registra solo el código y sigue con las demás', async () => {
    const db = crearDb({
      alertas: {
        'usuario-1_0': alerta(),
        'usuario-2_0': alerta({ uid: 'usuario-2' }),
      },
      dispositivos: {
        'usuario-1': { token: TOKEN },
        'usuario-2': { token: `${TOKEN}-2` },
      },
    });
    const messaging = crearMessaging({
      fallar: (mensaje) =>
        mensaje.token === TOKEN ? errorFcm('messaging/internal-error') : null,
    });

    const { resultado, registros } = await correr({
      db,
      messaging,
      ofertas: [oferta()],
    });

    assert.equal(messaging.enviados.length, 1);
    assert.equal(messaging.enviados[0].token, `${TOKEN}-2`);
    assert.equal(db.colecciones.dispositivos.has('usuario-1'), true);
    assert.equal(db.colecciones.avisos.has('usuario-1_0'), false);
    assert.deepEqual(resultado, { evaluadas: 2, enviadas: 1, fallidas: 1 });
    assert.ok(registros.includes('[avisos] error al enviar: messaging/internal-error'));
    assert.ok(registros.every((linea) => !linea.includes('detalle interno')));
  });

  test('respeta el tope de envíos por corrida', async () => {
    const alertas = {};
    const dispositivos = {};
    for (let i = 0; i < 5; i++) {
      alertas[`u${i}_0`] = alerta({ uid: `u${i}` });
      dispositivos[`u${i}`] = { token: `${TOKEN}-${i}` };
    }
    const db = crearDb({ alertas, dispositivos });
    const messaging = crearMessaging();

    const { resultado } = await correr({
      db,
      messaging,
      ofertas: [oferta()],
      limites: { alertas: 4, envios: 2 },
    });

    assert.equal(db.consultas[0].tope, 4);
    assert.equal(messaging.enviados.length, 2);
    assert.equal(resultado.enviadas, 2);
  });

  test('ignora alertas con forma inválida y ofertas sin precio entero', async () => {
    const db = crearDb({
      alertas: {
        'usuario-1_0': alerta({ objetivo_centavos: '50000' }),
        'usuario-1_1': alerta({ termino: 42 }),
        'usuario-1_2': alerta(),
      },
      dispositivos: { 'usuario-1': { token: TOKEN } },
    });
    const messaging = crearMessaging();

    await correr({
      db,
      messaging,
      ofertas: [oferta({ precioCentavos: 1.5 }), null, oferta({ clave: '300' })],
    });

    assert.equal(messaging.enviados.length, 1);
    assert.equal(messaging.enviados[0].data.alerta, 'usuario-1_2');
  });
});

test('leerOfertasDelDia lee el paquete de ofertas.json y rechaza uno sin lista', async () => {
  const fs = require('node:fs');
  const os = require('node:os');
  const path = require('node:path');
  const { leerOfertasDelDia } = require('../src/servicios/proveedorPreciosServicio');
  const carpeta = fs.mkdtempSync(path.join(os.tmpdir(), 'avisos-'));
  try {
    const valida = path.join(carpeta, 'ofertas.json');
    fs.writeFileSync(valida, JSON.stringify({ actualizadoEn: 'x', ofertas: [oferta()] }));
    assert.deepEqual((await leerOfertasDelDia(valida)).ofertas, [oferta()]);

    const invalida = path.join(carpeta, 'otra.json');
    fs.writeFileSync(invalida, JSON.stringify({ ofertas: 'no' }));
    await assert.rejects(leerOfertasDelDia(invalida), /no es válido/);
  } finally {
    fs.rmSync(carpeta, { recursive: true, force: true });
  }
});

describe('programarAvisos', () => {
  function relojFalso() {
    const reloj = { intervalos: [], esperas: [], limpiados: 0 };
    const temporizador = () => ({ unref() { temporizador.unref += 1; } });
    temporizador.unref = 0;
    reloj.temporizador = temporizador;
    reloj.setInterval = (fn, ms) => {
      reloj.intervalos.push({ fn, ms });
      return temporizador();
    };
    reloj.setTimeout = (fn, ms) => {
      reloj.esperas.push({ fn, ms });
      return temporizador();
    };
    reloj.clearInterval = () => {
      reloj.limpiados += 1;
    };
    reloj.clearTimeout = () => {
      reloj.limpiados += 1;
    };
    return reloj;
  }

  test('no arranca sin AVISOS_ALERTAS=1', () => {
    const reloj = relojFalso();
    const control = programarAvisos({ env: { ALERTAS_DB: 'firestore' }, reloj });
    assert.equal(control, null);
    assert.equal(reloj.intervalos.length, 0);
    assert.equal(reloj.esperas.length, 0);
  });

  test('sin ALERTAS_DB=firestore lo registra y no arranca', () => {
    const reloj = relojFalso();
    const registros = [];
    const control = programarAvisos({
      env: { AVISOS_ALERTAS: '1' },
      reloj,
      registrar: (linea) => registros.push(linea),
    });
    assert.equal(control, null);
    assert.equal(reloj.intervalos.length, 0);
    assert.deepEqual(registros, ['[avisos] desactivados: requieren ALERTAS_DB=firestore']);
  });

  test('cada 30 min por defecto, primera corrida al minuto y sin retener el proceso', () => {
    const reloj = relojFalso();
    const control = programarAvisos({
      env: { AVISOS_ALERTAS: '1', ALERTAS_DB: 'firestore' },
      reloj,
      correr: async () => {},
      registrar: () => {},
    });
    assert.ok(control);
    assert.equal(reloj.esperas[0].ms, 60 * 1000);
    assert.equal(reloj.intervalos[0].ms, 30 * 60 * 1000);
    assert.equal(reloj.temporizador.unref, 2);
    control.detener();
    assert.equal(reloj.limpiados, 2);
  });

  test('usa AVISOS_INTERVALO_MIN y descarta valores fuera de rango', () => {
    const minutos = (valor) => {
      const reloj = relojFalso();
      programarAvisos({
        env: { AVISOS_ALERTAS: '1', ALERTAS_DB: 'firestore', AVISOS_INTERVALO_MIN: valor },
        reloj,
        correr: async () => {},
        registrar: () => {},
      });
      return reloj.intervalos[0].ms / 60000;
    };
    assert.equal(minutos('15'), 15);
    assert.equal(minutos('1'), 30);
    assert.equal(minutos('abc'), 30);
    assert.equal(minutos('100000'), 30);
  });

  test('no solapa corridas y un fallo (p. ej. sin credencial) no tumba el servidor', async () => {
    const reloj = relojFalso();
    const registros = [];
    let liberar;
    let corridas = 0;
    const control = programarAvisos({
      env: { AVISOS_ALERTAS: '1', ALERTAS_DB: 'firestore' },
      reloj,
      registrar: (linea) => registros.push(linea),
      correr: () => {
        corridas += 1;
        return new Promise((resolve) => {
          liberar = resolve;
        });
      },
    });
    const tic = reloj.intervalos[0].fn;
    const primera = tic();
    await tic(); // la anterior sigue en curso: se omite
    assert.equal(corridas, 1);
    liberar();
    await primera;

    const fallida = programarAvisos({
      env: { AVISOS_ALERTAS: '1', ALERTAS_DB: 'firestore' },
      reloj,
      registrar: (linea) => registros.push(linea),
      correr: async () => {
        const error = new Error('Firebase Admin no configurado');
        error.codigo = 'CONFIG';
        throw error;
      },
    });
    await reloj.intervalos[1].fn();
    assert.ok(registros.includes('[avisos] corrida fallida: CONFIG'));
    control.detener();
    fallida.detener();
  });

  test('detener() evita nuevas corridas', async () => {
    const reloj = relojFalso();
    let corridas = 0;
    const control = programarAvisos({
      env: { AVISOS_ALERTAS: '1', ALERTAS_DB: 'firestore' },
      reloj,
      registrar: () => {},
      correr: async () => {
        corridas += 1;
      },
    });
    control.detener();
    await reloj.esperas[0].fn();
    assert.equal(corridas, 0);
  });
});
