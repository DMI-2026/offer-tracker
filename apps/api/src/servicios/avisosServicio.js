// apps/api/src/servicios/avisosServicio.js
// Avisos push de las alertas de precio (D-05, A-03, M-09). Cada corrida lee
// las alertas activas de Firestore, las compara con las ofertas del día
// (ofertas.json) y, si alguna llega al precio objetivo, manda un aviso por
// FCM al dispositivo del dueño (`dispositivos/{uid}`). `avisos/{alertaId}`
// guarda el último aviso para no repetirlo.
//
// evaluarAlertas recibe todo inyectado (db, messaging, ofertas, ahora) y se
// prueba sin red. Los logs solo llevan conteos y códigos de error: nunca uid,
// correo, término ni token.

const { normalizarTexto } = require('./productosServicio');

const CANAL_ANDROID = 'avisos_precio';
const LIMITES_POR_DEFECTO = { alertas: 500, envios: 200 };
const ESPERA_ENTRE_AVISOS_MS = 12 * 60 * 60 * 1000;
const MAX_TERMINO_TITULO = 40;
const MAX_TIENDA = 40;
const MINUTOS_POR_DEFECTO = 30;
const MINUTOS_MINIMO = 5;
const MINUTOS_MAXIMO = 24 * 60;
const PRIMERA_CORRIDA_MS = 60 * 1000;

// FCM ya no acepta el token: se borra el dispositivo para no reintentar.
const ERRORES_DE_TOKEN = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

/** Palabras de dos o más letras, en minúsculas y sin acentos. */
function palabras(texto) {
  return normalizarTexto(String(texto || ''))
    .split(/[^a-z0-9]+/)
    .filter((palabra) => palabra.length >= 2);
}

/**
 * Cada palabra del término aparece como palabra completa en el título
 * (también en plural con -s o -es): «pan» no coincide con «pantalla».
 */
function coincide(termino, titulo) {
  const buscadas = palabras(termino);
  if (!buscadas.length) return false;
  const delTitulo = new Set(palabras(titulo));
  return buscadas.every(
    (palabra) =>
      delTitulo.has(palabra) || delTitulo.has(`${palabra}s`) || delTitulo.has(`${palabra}es`),
  );
}

function formatearPesos(centavos) {
  const entero = String(Math.floor(centavos / 100)).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return `$${entero}.${String(centavos % 100).padStart(2, '0')}`;
}

function recortar(texto, maximo) {
  const limpio = String(texto).trim().replace(/\s+/g, ' ');
  return limpio.length <= maximo ? limpio : `${limpio.slice(0, maximo - 1).trimEnd()}…`;
}

function esHttps(enlace) {
  try {
    return typeof enlace === 'string' && new URL(enlace).protocol === 'https:';
  } catch {
    return false;
  }
}

function alertaValida(datos) {
  return (
    datos &&
    typeof datos.uid === 'string' &&
    datos.uid.length > 0 &&
    typeof datos.termino === 'string' &&
    Number.isInteger(datos.objetivo_centavos) &&
    datos.objetivo_centavos > 0
  );
}

function ofertaValida(oferta) {
  return (
    oferta &&
    typeof oferta.titulo === 'string' &&
    typeof oferta.tienda === 'string' &&
    Number.isInteger(oferta.precioCentavos) &&
    oferta.precioCentavos > 0 &&
    oferta.moneda === 'MXN' &&
    (typeof oferta.clave === 'string' || typeof oferta.id === 'string')
  );
}

/** La oferta más barata que coincide y está en el objetivo o debajo. */
function mejorOferta(alerta, ofertas) {
  let mejor = null;
  for (const oferta of ofertas) {
    if (
      oferta.precioCentavos <= alerta.objetivo_centavos &&
      coincide(alerta.termino, oferta.titulo) &&
      (!mejor || oferta.precioCentavos < mejor.precioCentavos)
    ) {
      mejor = oferta;
    }
  }
  return mejor;
}

/** Antirepetición: misma oferta sin bajar más, o menos de 12 h del último. */
function yaAvisado(aviso, oferta, ahora) {
  if (!aviso) return false;
  const clave = String(oferta.clave || oferta.id);
  if (aviso.clave === clave && Number.isInteger(aviso.precio_centavos)) {
    if (oferta.precioCentavos >= aviso.precio_centavos) return true;
  }
  const enviado = Date.parse(aviso.enviado);
  return Number.isFinite(enviado) && ahora.getTime() - enviado < ESPERA_ENTRE_AVISOS_MS;
}

function crearMensaje({ token, alertaId, alerta, oferta }) {
  const data = { alerta: alertaId };
  if (esHttps(oferta.enlace)) data.enlace = oferta.enlace;
  return {
    token,
    notification: {
      title: `Bajó de precio: ${recortar(alerta.termino, MAX_TERMINO_TITULO)}`,
      body:
        `${recortar(oferta.tienda, MAX_TIENDA)}: ${formatearPesos(oferta.precioCentavos)}` +
        ` (tu objetivo: ${formatearPesos(alerta.objetivo_centavos)})`,
    },
    data,
    android: {
      priority: 'high',
      notification: { channelId: CANAL_ANDROID },
    },
  };
}

function codigoDe(error) {
  const codigo = error && (error.code || error.codigo || (error.errorInfo && error.errorInfo.code));
  return typeof codigo === 'string' && codigo ? codigo : 'desconocido';
}

/**
 * Evalúa las alertas activas y manda los avisos que tocan.
 * @param {object} opciones
 * @param {object} opciones.db Firestore (firebase-admin)
 * @param {{send: Function}} opciones.messaging Messaging (firebase-admin)
 * @param {Array<object>} opciones.ofertas `ofertas` de ofertas.json
 * @param {Date} [opciones.ahora]
 * @param {(linea: string) => void} [opciones.registrar]
 * @param {{alertas?: number, envios?: number}} [opciones.limites]
 * @returns {Promise<{evaluadas: number, enviadas: number, fallidas: number}>}
 */
async function evaluarAlertas({
  db,
  messaging,
  ofertas,
  ahora = new Date(),
  registrar = console.log,
  limites = {},
}) {
  const topes = { ...LIMITES_POR_DEFECTO, ...limites };
  const candidatas = (Array.isArray(ofertas) ? ofertas : []).filter(ofertaValida);
  const conteo = { evaluadas: 0, enviadas: 0, fallidas: 0 };
  const tokens = new Map();

  const snapshot = await db
    .collection('alertas')
    .where('activa', '==', true)
    .limit(topes.alertas)
    .get();

  async function tokenDe(uid) {
    if (!tokens.has(uid)) {
      const documento = await db.collection('dispositivos').doc(uid).get();
      const token = documento.exists ? documento.data().token : null;
      tokens.set(uid, typeof token === 'string' && token ? token : null);
    }
    return tokens.get(uid);
  }

  for (const documento of snapshot.docs) {
    const alerta = documento.data();
    if (!alertaValida(alerta)) continue;
    conteo.evaluadas += 1;
    if (conteo.enviadas + conteo.fallidas >= topes.envios) continue;

    const oferta = mejorOferta(alerta, candidatas);
    if (!oferta) continue;

    try {
      const avisoRef = db.collection('avisos').doc(documento.id);
      const aviso = await avisoRef.get();
      if (yaAvisado(aviso.exists ? aviso.data() : null, oferta, ahora)) continue;

      const token = await tokenDe(alerta.uid);
      if (!token) continue;

      try {
        await messaging.send(crearMensaje({ token, alertaId: documento.id, alerta, oferta }));
      } catch (error) {
        conteo.fallidas += 1;
        const codigo = codigoDe(error);
        if (ERRORES_DE_TOKEN.has(codigo)) {
          tokens.set(alerta.uid, null);
          await db.collection('dispositivos').doc(alerta.uid).delete();
        } else {
          registrar(`[avisos] error al enviar: ${codigo}`);
        }
        continue;
      }
      conteo.enviadas += 1;
      await avisoRef.set({
        clave: String(oferta.clave || oferta.id),
        precio_centavos: oferta.precioCentavos,
        enviado: ahora.toISOString(),
      });
    } catch (error) {
      // Una lectura o escritura fallida de Firestore no corta la corrida.
      registrar(`[avisos] error con una alerta: ${codigoDe(error)}`);
    }
  }

  registrar(
    `[avisos] evaluadas=${conteo.evaluadas} enviadas=${conteo.enviadas} fallidas=${conteo.fallidas}`,
  );
  return conteo;
}

function minutosDeIntervalo(valor) {
  const minutos = Number(valor);
  if (!Number.isInteger(minutos) || minutos < MINUTOS_MINIMO || minutos > MINUTOS_MAXIMO) {
    return MINUTOS_POR_DEFECTO;
  }
  return minutos;
}

/** Corrida real: Firestore y FCM de firebase-admin y el ofertas.json del servidor. */
async function correrConFirebase({ registrar }) {
  const { obtenerFirestore, obtenerMessaging } = require('../firebaseAdmin');
  const { leerOfertasDelDia } = require('./proveedorPreciosServicio');
  const db = obtenerFirestore();
  const messaging = obtenerMessaging();
  const paquete = await leerOfertasDelDia();
  return evaluarAlertas({ db, messaging, ofertas: paquete.ofertas, registrar });
}

const RELOJ_REAL = { setInterval, setTimeout, clearInterval, clearTimeout };

/**
 * Programa las corridas si AVISOS_ALERTAS=1 y ALERTAS_DB=firestore. Los
 * temporizadores no retienen el proceso (unref) y nunca se solapan dos
 * corridas. Devuelve `{detener}` o null si los avisos están apagados.
 */
function programarAvisos({
  env = process.env,
  reloj = RELOJ_REAL,
  registrar = console.log,
  correr = correrConFirebase,
} = {}) {
  if (env.AVISOS_ALERTAS !== '1') return null;
  if (env.ALERTAS_DB !== 'firestore') {
    registrar('[avisos] desactivados: requieren ALERTAS_DB=firestore');
    return null;
  }
  const minutos = minutosDeIntervalo(env.AVISOS_INTERVALO_MIN);
  let enCurso = false;
  let detenido = false;

  async function tic() {
    if (enCurso || detenido) return;
    enCurso = true;
    try {
      await correr({ registrar });
    } catch (error) {
      // Sin credencial o sin ofertas.json: se registra y el servidor sigue.
      registrar(`[avisos] corrida fallida: ${codigoDe(error)}`);
    } finally {
      enCurso = false;
    }
  }

  const primera = reloj.setTimeout(tic, PRIMERA_CORRIDA_MS);
  const intervalo = reloj.setInterval(tic, minutos * 60 * 1000);
  primera.unref();
  intervalo.unref();
  registrar(`[avisos] activos cada ${minutos} min`);

  return {
    detener() {
      detenido = true;
      reloj.clearTimeout(primera);
      reloj.clearInterval(intervalo);
    },
  };
}

module.exports = {
  CANAL_ANDROID,
  ERRORES_DE_TOKEN,
  coincide,
  evaluarAlertas,
  formatearPesos,
  programarAvisos,
};
