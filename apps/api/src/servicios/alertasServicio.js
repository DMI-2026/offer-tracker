// apps/api/src/servicios/alertasServicio.js
const crypto = require('crypto');
const fs = require('node:fs');
const path = require('node:path');
const { AppError } = require('../dominio/errors');
const {
  validarProducto,
  validarMoneda,
  validarPrecioCentavos,
} = require('../dominio/validacion');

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
  if (typeof usuarioId !== 'string' || usuarioId.trim().length < 1 || usuarioId.length > 128) {
    throw new AppError('usuarioId es obligatorio');
  }
  const productoInvalido = validarProducto(productoId);
  if (productoInvalido) {
    throw new AppError(productoInvalido);
  }
  const monedaInvalida = validarMoneda(moneda);
  if (monedaInvalida) {
    throw new AppError(monedaInvalida);
  }
  const precioInvalido = validarPrecioCentavos(montoObjetivoCentavos);
  if (precioInvalido) {
    throw new AppError(precioInvalido);
  }

  if (alertasEnMemoria.length >= MAX_TOTAL) {
    throw new AppError('El servicio de alertas está lleno. Intenta más tarde.', {
      estado: 503,
      codigo: 'SERVICIO_LLENO',
    });
  }
  const delUsuario = alertasEnMemoria.filter((a) => a.usuarioId === usuarioId.trim()).length;
  if (delUsuario >= MAX_POR_USUARIO) {
    throw new AppError(`Máximo ${MAX_POR_USUARIO} alertas por usuario.`, {
      estado: 429,
      codigo: 'LIMITE_ALERTAS',
    });
  }

  const nuevaAlerta = {
    id: crypto.randomUUID(),
    usuarioId: usuarioId.trim(),
    productoId: productoId.trim(),
    montoObjetivoCentavos,
    moneda: moneda.trim().toUpperCase(),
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

