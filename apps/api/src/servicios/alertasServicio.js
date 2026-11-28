// apps/api/src/servicios/alertasServicio.js
const crypto = require('crypto');

const alertasEnMemoria = [];

/**
 * Registra una alerta de bajada de precio para un producto (H-03).
 *
 * @param {object} params
 * @param {string} params.usuarioId - ID del usuario autenticado
 * @param {string} params.productoId - ID del producto a vigilar
 * @param {number} params.montoObjetivoCentavos - Monto en centavos enteros (M-01)
 * @param {string} [params.moneda='MXN'] - Moneda de la alerta
 * @returns {object} Alerta registrada
 */
function crearAlerta({ usuarioId, productoId, montoObjetivoCentavos, moneda = 'MXN' }) {
  if (typeof usuarioId !== 'string' || usuarioId.trim().length < 1) {
    throw new Error('usuarioId es obligatorio');
  }
  if (
    typeof productoId !== 'string' ||
    productoId.trim().length < 2 ||
    productoId.length > 120
  ) {
    throw new Error('productoId es obligatorio');
  }
  if (typeof moneda !== 'string' || moneda.trim().length !== 3) {
    throw new Error('moneda debe tener 3 caracteres');
  }

  if (
    typeof montoObjetivoCentavos !== 'number' ||
    !Number.isInteger(montoObjetivoCentavos) ||
    montoObjetivoCentavos <= 0
  ) {
    throw new Error('montoObjetivoCentavos debe ser un entero positivo en centavos');
  }

  const nuevaAlerta = {
    id: crypto.randomUUID(),
    usuarioId: usuarioId.trim(),
    productoId,
    montoObjetivoCentavos,
    moneda,
    estado: 'activa', // activa | atendida (M-03)
    creadoEn: new Date().toISOString(),
  };

  alertasEnMemoria.push(nuevaAlerta);
  return nuevaAlerta;
}

/**
 * Lista únicamente las alertas del usuario autenticado (mínimo privilegio).
 * @param {string} uid Identidad verificada por el token
 * @returns {Array<object>}
 */
function listarAlertas(uid) {
  if (typeof uid !== 'string' || !uid) return [];
  return alertasEnMemoria.filter((alerta) => alerta.usuarioId === uid);
}

module.exports = {
  crearAlerta,
  listarAlertas,
};

