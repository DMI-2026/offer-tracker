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
  if (!productoId || typeof productoId !== 'string') {
    throw new Error('productoId es obligatorio');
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
    usuarioId: usuarioId || 'usuario-anonimo',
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
 * Lista las alertas registradas en memoria.
 * @returns {Array<object>}
 */
function listarAlertas() {
  return [...alertasEnMemoria];
}

module.exports = {
  crearAlerta,
  listarAlertas,
};

