// apps/api/src/servicios/alertasServicio.js
const crypto = require('crypto');
const { AppError } = require('../dominio/errors');
const {
  validarProducto,
  validarMoneda,
  validarPrecioCentavos,
} = require('../dominio/validacion');
const { crearRepositorioAlertas } = require('../db/alertasRepositorio');

const MAX_POR_USUARIO = 50;
const MAX_TOTAL = 5000;
const MONEDA_POR_DEFECTO = 'MXN';
const ESTADO_INICIAL = 'activa';

function crearServicioAlertas({ repositorio = crearRepositorioAlertas() } = {}) {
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
  function crearAlerta({
    usuarioId,
    productoId,
    montoObjetivoCentavos,
    moneda = MONEDA_POR_DEFECTO,
  }) {
    if (
      typeof usuarioId !== 'string' ||
      usuarioId.trim().length < 1 ||
      usuarioId.length > 128
    ) {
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

    const uidLimpio = usuarioId.trim();
    if (repositorio.contarTotal() >= MAX_TOTAL) {
      throw new AppError(
        'El servicio de alertas está lleno. Intenta más tarde.',
        {
          estado: 503,
          codigo: 'SERVICIO_LLENO',
        },
      );
    }
    if (repositorio.contarPorUsuario(uidLimpio) >= MAX_POR_USUARIO) {
      throw new AppError(`Máximo ${MAX_POR_USUARIO} alertas por usuario.`, {
        estado: 429,
        codigo: 'LIMITE_ALERTAS',
      });
    }

    const nuevaAlerta = {
      id: crypto.randomUUID(),
      usuarioId: uidLimpio,
      productoId: productoId.trim(),
      montoObjetivoCentavos,
      moneda: moneda.trim().toUpperCase(),
      estado: ESTADO_INICIAL, // activa | atendida (M-03)
      creadoEn: new Date().toISOString(),
    };

    return repositorio.guardar(nuevaAlerta);
  }

  /**
   * Lista únicamente las alertas del usuario autenticado (mínimo privilegio).
   * @param {string} uid Identidad verificada por el token
   * @returns {Array<object>}
   */
  function listarAlertas(uid) {
    return repositorio.listarPorUsuario(uid);
  }

  return {
    crearAlerta,
    listarAlertas,
    repositorio,
  };
}

const servicioPorDefecto = crearServicioAlertas();

module.exports = {
  crearServicioAlertas,
  crearAlerta: servicioPorDefecto.crearAlerta,
  listarAlertas: servicioPorDefecto.listarAlertas,
};
