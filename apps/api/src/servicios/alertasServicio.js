// apps/api/src/servicios/alertasServicio.js
const crypto = require('crypto');
const fs = require('node:fs');
const path = require('node:path');

const RUTA_PERSISTENCIA = process.env.ALERTAS_JSON || '';

function cargarAlertas() {
  if (!RUTA_PERSISTENCIA) return [];
  try {
    const datos = JSON.parse(fs.readFileSync(RUTA_PERSISTENCIA, 'utf8'));
    return Array.isArray(datos) ? datos : [];
  } catch (error) {
    return [];
  }
}

function guardarAlertas(alertas) {
  if (!RUTA_PERSISTENCIA) return;
  try {
    const carpeta = path.dirname(RUTA_PERSISTENCIA);
    if (!fs.existsSync(carpeta)) fs.mkdirSync(carpeta, { recursive: true });
    const temporal = `${RUTA_PERSISTENCIA}.tmp`;
    fs.writeFileSync(temporal, JSON.stringify(alertas), 'utf8');
    fs.renameSync(temporal, RUTA_PERSISTENCIA);
  } catch (error) {
    console.error('[alertas] no se pudo persistir:', error.message);
  }
}

const alertasEnMemoria = cargarAlertas();
const MAX_POR_USUARIO = 50;
const MAX_TOTAL = 5000;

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

  if (alertasEnMemoria.length >= MAX_TOTAL) {
    const error = new Error('El servicio de alertas está lleno. Intenta más tarde.');
    error.estado = 503;
    throw error;
  }
  const delUsuario = alertasEnMemoria.filter((a) => a.usuarioId === usuarioId.trim()).length;
  if (delUsuario >= MAX_POR_USUARIO) {
    const error = new Error(`Máximo ${MAX_POR_USUARIO} alertas por usuario.`);
    error.estado = 429;
    throw error;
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
  guardarAlertas(alertasEnMemoria);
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

