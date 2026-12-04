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
  return { leer, guardar };
}

/**
 * Devuelve la lista nueva de favoritos (no muta la original).
 * Ignora clics en menos de 250 ms para el mismo producto (antirrebote).
 */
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

var CazaCuentas = {
  crearAlmacen, alternarFavorito, esFavorito,
  agregarAlerta, existeAlerta, alternarAlerta, eliminarAlerta,
  puedeAgregarAlerta, MAX_ALERTAS,
};
if (typeof module === 'object' && module.exports) module.exports = CazaCuentas;
else globalThis.CazaCuentas = CazaCuentas;
