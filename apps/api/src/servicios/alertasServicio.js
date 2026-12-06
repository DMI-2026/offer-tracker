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
const MONEDA = 'MXN';
const ESTADO_INICIAL = 'activa';

function noDisponible() {
  return new AppError('No se pudo guardar la alerta. Intenta más tarde.', {
    estado: 503,
    codigo: 'ALERTAS_NO_DISPONIBLE',
  });
}

function validarEntrada({ usuarioId, productoId, montoObjetivoCentavos, moneda }) {
  if (
    typeof usuarioId !== 'string' ||
    usuarioId.trim().length < 1 ||
    usuarioId.length > 128
  ) {
    throw new AppError('usuarioId es obligatorio');
  }
  const productoInvalido = validarProducto(productoId);
  if (productoInvalido) throw new AppError(productoInvalido);
  const monedaInvalida = validarMoneda(moneda);
  if (monedaInvalida) throw new AppError(monedaInvalida);
  // M-07: el documento de alertas (app y reglas) no guarda moneda; todo es MXN.
  if (moneda.trim().toUpperCase() !== MONEDA) {
    throw new AppError('Las alertas solo aceptan MXN.');
  }
  const precioInvalido = validarPrecioCentavos(montoObjetivoCentavos);
  if (precioInvalido) throw new AppError(precioInvalido);
}

function crearServicioAlertas({
  repositorio = crearRepositorioAlertas(),
  registrarError = console.error,
} = {}) {
  // Registra solo el código del error (sin mensaje ni datos del usuario).
  function registrarFallo(accion, error) {
    registrarError(`[alertas] no se pudo ${accion}:`, (error && error.code) || 'ERROR');
  }

  /**
   * Registra una alerta de bajada de precio (H-03). Responde cuando el
   * repositorio confirmó la escritura; si falla, lanza 503 y no se guarda nada.
   *
   * @param {object} params
   * @param {string} params.usuarioId - ID del usuario autenticado
   * @param {string} params.productoId - Producto a vigilar
   * @param {number} params.montoObjetivoCentavos - Centavos enteros (M-01)
   * @param {string} [params.moneda='MXN']
   * @returns {Promise<object>} Alerta registrada
   */
  async function crearAlerta({
    usuarioId,
    productoId,
    montoObjetivoCentavos,
    moneda = MONEDA,
  }) {
    validarEntrada({ usuarioId, productoId, montoObjetivoCentavos, moneda });
    const uid = usuarioId.trim();

    let total;
    let delUsuario;
    try {
      [total, delUsuario] = await Promise.all([
        repositorio.contarTotal(),
        repositorio.contarPorUsuario(uid),
      ]);
    } catch (error) {
      registrarFallo('contar', error);
      throw noDisponible();
    }
    if (total >= MAX_TOTAL) {
      throw new AppError('El servicio de alertas está lleno. Intenta más tarde.', {
        estado: 503,
        codigo: 'SERVICIO_LLENO',
      });
    }
    if (delUsuario >= MAX_POR_USUARIO) {
      throw new AppError(`Máximo ${MAX_POR_USUARIO} alertas por usuario.`, {
        estado: 429,
        codigo: 'LIMITE_ALERTAS',
      });
    }

    const nuevaAlerta = {
      id: crypto.randomUUID(),
      usuarioId: uid,
      productoId: productoId.trim(),
      montoObjetivoCentavos,
      moneda: MONEDA,
      estado: ESTADO_INICIAL, // activa | atendida (M-03)
      creadoEn: new Date().toISOString(),
    };

    try {
      await repositorio.guardar(nuevaAlerta);
    } catch (error) {
      registrarFallo('guardar', error);
      throw noDisponible();
    }
    return nuevaAlerta;
  }

  /**
   * Lista únicamente las alertas del usuario autenticado (mínimo privilegio).
   * @param {string} uid Identidad verificada por el token
   * @returns {Promise<Array<object>>}
   */
  async function listarAlertas(uid) {
    if (typeof uid !== 'string' || !uid) return [];
    try {
      return await repositorio.listarPorUsuario(uid);
    } catch (error) {
      registrarFallo('listar', error);
      throw new AppError('No se pudieron leer las alertas. Intenta más tarde.', {
        estado: 503,
        codigo: 'ALERTAS_NO_DISPONIBLE',
      });
    }
  }

  return { crearAlerta, listarAlertas, repositorio };
}

let servicioPorDefecto;
function porDefecto() {
  // Se crea al primer uso: requerir el módulo no abre conexiones.
  if (!servicioPorDefecto) servicioPorDefecto = crearServicioAlertas();
  return servicioPorDefecto;
}

module.exports = {
  crearServicioAlertas,
  crearAlerta: (params) => porDefecto().crearAlerta(params),
  listarAlertas: (uid) => porDefecto().listarAlertas(uid),
};
