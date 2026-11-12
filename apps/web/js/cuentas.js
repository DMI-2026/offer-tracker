// Cuentas del usuario: favoritos y alertas.
// Todo pasa por un adaptador de almacenamiento, así se puede probar sin navegador.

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

/** Devuelve la lista nueva de favoritos (no muta la original). */
function alternarFavorito(favoritos, id) {
  return favoritos.includes(id) ? favoritos.filter((f) => f !== id) : [...favoritos, id];
}

function esFavorito(favoritos, id) {
  return favoritos.includes(id);
}

/** Agrega una alerta al inicio de la lista. */
function agregarAlerta(alertas, alerta) {
  return [{ activa: true, creada: alerta.creada || null, ...alerta }, ...alertas];
}

/** true si ya existe una alerta para ese producto con ese monto. */
function existeAlerta(alertas, productoId, objetivo) {
  return alertas.some((a) => a.productoId === productoId && a.objetivo === objetivo);
}

function alternarAlerta(alertas, id) {
  return alertas.map((a) => (a.id === id ? { ...a, activa: !a.activa } : a));
}

function eliminarAlerta(alertas, id) {
  return alertas.filter((a) => a.id !== id);
}

module.exports = {
  crearAlmacen, alternarFavorito, esFavorito,
  agregarAlerta, existeAlerta, alternarAlerta, eliminarAlerta,
};
