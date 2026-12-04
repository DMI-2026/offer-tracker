// Cuentas del usuario: favoritos y alertas.
// Todo pasa por un adaptador de almacenamiento, así se puede probar sin navegador.

const TIEMPO_MINIMO_MS = 250;
const ultimosClics = new Map();

function reiniciarAntirrebote() {
  ultimosClics.clear();
}

function crearAlmacen(storage, clave) {
  const k = clave || 'cazaofertas.v1';
  function leer() {
    try {
      return JSON.parse((storage && storage.getItem(k)) || '{}');
    } catch (e) {
      return {};
    }
  }
  function guardar(datos) {
    if (storage) storage.setItem(k, JSON.stringify(datos));
    return datos;
  }
  return { leer, guardar };
}

/**
 * Devuelve la lista nueva de favoritos (no muta la original).
 * Ignora clics en menos de 250 ms para el mismo producto (antirrebote).
 */
function alternarFavorito(favoritos, id, ahora = Date.now()) {
  const previo = ultimosClics.get(id) || 0;
  if (ahora - previo < TIEMPO_MINIMO_MS) {
    return favoritos;
  }
  ultimosClics.set(id, ahora);
  return favoritos.includes(id) ? favoritos.filter((f) => f !== id) : [...favoritos, id];
}

function esFavorito(favoritos, id) {
  return favoritos.includes(id);
}

/** Agrega una alerta al inicio de la lista. */
function agregarAlerta(alertas, alerta) {
  return [{ activa: true, notificada: false, creada: alerta.creada || null, ...alerta }, ...alertas];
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

var CazaCuentas = {
  crearAlmacen, alternarFavorito, esFavorito,
  agregarAlerta, existeAlerta, alternarAlerta, eliminarAlerta,
  reiniciarAntirrebote, TIEMPO_MINIMO_MS,
};
if (typeof module === 'object' && module.exports) module.exports = CazaCuentas;
else globalThis.CazaCuentas = CazaCuentas;
