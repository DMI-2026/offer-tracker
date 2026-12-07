// apps/api/src/servicios/alertasServicio.js
const { AppError } = require('../dominio/errors');
const {
  validarProducto,
  validarMoneda,
  validarPrecioCentavos,
} = require('../dominio/validacion');
const { crearRepositorioAlertas } = require('../db/alertasRepositorio');

// C-21: el ID de una alerta es su ranura `{uid}_0` a `{uid}_49`, igual que en
// la app y en firestore.rules (ranuraDeAlerta). Así el tope de 50 es el mismo
// para la API y para la app sin un contador aparte.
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

function limiteAlcanzado() {
  return new AppError(`Máximo ${MAX_POR_USUARIO} alertas por usuario. Borra una para crear otra.`, {
    estado: 409,
    codigo: 'LIMITE_ALERTAS',
  });
}

/** IDs de ranura de un usuario, en orden: `{uid}_0` … `{uid}_49` (C-21). */
function ranurasDe(uid) {
  return Array.from({ length: MAX_POR_USUARIO }, (_, i) => `${uid}_${i}`);
}

function validarEntrada({ usuarioId, productoId, montoObjetivoCentavos, moneda }) {
  if (
    typeof usuarioId !== 'string' ||
    usuarioId.trim().length < 1 ||
    usuarioId.length > 128
  ) {
    throw new AppError('usuarioId es obligatorio');
  }
  // Solo texto: un número o un arreglo pasarían la validación compartida (que
  // convierte a texto) y romperían después en .trim(). Lo que no es texto se
  // valida como vacío para dar el mismo mensaje público.
  const productoInvalido = validarProducto(typeof productoId === 'string' ? productoId : '');
  if (productoInvalido) throw new AppError(productoInvalido);
  const monedaInvalida = validarMoneda(typeof moneda === 'string' ? moneda : '');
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
   * Registra una alerta de bajada de precio (H-03) en la primera ranura libre
   * `{uid}_N` (C-21). Responde cuando el repositorio confirmó la escritura; si
   * falla, lanza 503 y no se guarda nada. Con las 50 ranuras ocupadas lanza
   * 409 LIMITE_ALERTAS.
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
    let existentes;
    try {
      [total, delUsuario, existentes] = await Promise.all([
        repositorio.contarTotal(),
        repositorio.contarPorUsuario(uid),
        repositorio.listarPorUsuario(uid),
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
    if (delUsuario >= MAX_POR_USUARIO) throw limiteAlcanzado();

    const ocupadas = new Set(existentes.map((alerta) => alerta.id));
    const datos = {
      usuarioId: uid,
      productoId: productoId.trim(),
      montoObjetivoCentavos,
      moneda: MONEDA,
      estado: ESTADO_INICIAL, // activa | atendida (M-03)
      creadoEn: new Date().toISOString(),
    };

    // `crear` no pisa un documento existente: si la app ocupó la ranura entre
    // la lectura y la escritura, se prueba la siguiente libre.
    for (const id of ranurasDe(uid)) {
      if (ocupadas.has(id)) continue;
      const nuevaAlerta = { id, ...datos };
      let creada;
      try {
        creada = await repositorio.crear(nuevaAlerta);
      } catch (error) {
        registrarFallo('guardar', error);
        throw noDisponible();
      }
      if (creada) return nuevaAlerta;
    }
    throw limiteAlcanzado();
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
