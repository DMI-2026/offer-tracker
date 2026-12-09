// Cuentas del usuario: favoritos y alertas.
// Todo pasa por un adaptador de almacenamiento, así se puede probar sin navegador.

function crearAlmacen(storage, clave) {
  const k = clave || 'cazaofertas.v1';
  function leer() {
    try {
      const datos = JSON.parse((storage && storage.getItem(k)) || '{}');
      return datos && typeof datos === 'object' ? datos : {};
    } catch (e) {
      return {};
    }
  }
  function guardar(datos) {
    if (!storage) return datos;
    try {
      storage.setItem(k, JSON.stringify(datos));
    } catch (e) {
      // Cuota llena o almacenamiento bloqueado: la app sigue en memoria.
    }
    return datos;
  }
  /** Como guardar, pero devuelve false si el almacenamiento rechazó la escritura (cuota llena). */
  function guardarSeguro(datos) {
    if (!storage) return false;
    try {
      storage.setItem(k, JSON.stringify(datos));
      return true;
    } catch (e) {
      return false;
    }
  }
  return { leer, guardar, guardarSeguro };
}

/** Devuelve la lista nueva de favoritos (no muta la original). */
function alternarFavorito(favoritos, id) {
  return favoritos.includes(id) ? favoritos.filter((f) => f !== id) : [...favoritos, id];
}

function esFavorito(favoritos, id) {
  return favoritos.includes(id);
}

/** Agrega una alerta al inicio de la lista. */
function agregarAlerta(alertas, alerta) {
  return [{ activa: true, notificada: false, creada: alerta.creada || null, ...alerta }, ...alertas];
}

/** Tope local de alertas para no llenar el almacenamiento del navegador. */
var MAX_ALERTAS = 100;

function puedeAgregarAlerta(alertas) {
  return !Array.isArray(alertas) || alertas.length < MAX_ALERTAS;
}

/** true si ya existe una alerta para ese producto con ese monto. */
function existeAlerta(alertas, productoId, objetivo) {
  return alertas.some((a) => a.productoId === productoId && a.objetivo === objetivo);
}

function alternarAlerta(alertas, id) {
  return alertas.map((a) => (a.id === id ? { ...a, activa: !a.activa, notificada: a.activa ? a.notificada : false } : a));
}

function eliminarAlerta(alertas, id) {
  return alertas.filter((a) => a.id !== id);
}

// Antes el id de una oferta real era «real-rN-clave», con N = posición en el
// feed, y cambiaba en cada actualización (#109). Ahora es «real-clave».
const ID_VIEJO = /^real-r\d+-(.+)$/;
// Ids del catálogo de ejemplo (js/datos.js): productos inventados que la web
// ya no muestra; no deben quedar como guardados reales.
const ID_EJEMPLO = /^p\d+$/;

function idMigrado(id) {
  const texto = String(id == null ? '' : id);
  const viejo = texto.match(ID_VIEJO);
  return viejo ? 'real-' + viejo[1] : texto;
}

/**
 * Pasa los guardados de localStorage al formato de id estable y descarta los
 * del catálogo de ejemplo. No muta la entrada; `cambio` dice si hay que
 * volver a guardar.
 */
function migrarGuardados(datos) {
  const entrada = datos && typeof datos === 'object' ? datos : {};
  const favoritos = [];
  (Array.isArray(entrada.favoritos) ? entrada.favoritos : []).forEach((id) => {
    const nuevo = idMigrado(id);
    if (!ID_EJEMPLO.test(nuevo) && !favoritos.includes(nuevo)) favoritos.push(nuevo);
  });
  const alertas = (Array.isArray(entrada.alertas) ? entrada.alertas : [])
    .filter((a) => a && typeof a === 'object' && !ID_EJEMPLO.test(idMigrado(a.productoId)))
    .map((a) => ({ ...a, productoId: idMigrado(a.productoId) }));
  const snapshots = {};
  const previos = entrada.snapshots && typeof entrada.snapshots === 'object' ? entrada.snapshots : {};
  Object.keys(previos).forEach((llave) => {
    const nueva = idMigrado(llave);
    if (ID_EJEMPLO.test(nueva) || !previos[llave] || typeof previos[llave] !== 'object') return;
    // Si hay dos copias (rN distintos), gana la que ya usaba el id nuevo.
    if (snapshots[nueva] && llave !== nueva) return;
    snapshots[nueva] = { ...previos[llave], id: nueva };
  });
  const resultado = { favoritos, alertas, snapshots };
  const cambio =
    JSON.stringify(resultado) !==
    JSON.stringify({ favoritos: entrada.favoritos || [], alertas: entrada.alertas || [], snapshots: previos });
  return { ...resultado, cambio };
}

var CazaCuentas = {
  crearAlmacen, alternarFavorito, esFavorito,
  agregarAlerta, existeAlerta, alternarAlerta, eliminarAlerta,
  puedeAgregarAlerta, MAX_ALERTAS, migrarGuardados, idMigrado,
};
if (typeof module === 'object' && module.exports) module.exports = CazaCuentas;
else globalThis.CazaCuentas = CazaCuentas;
