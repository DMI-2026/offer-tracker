// apps/api/src/seguridad.js
// Middlewares propios (sin dependencias extra): cabeceras, CORS por lista,
// límite de peticiones en memoria y manejo de errores sin filtrar detalles.

const { AppError } = require('./dominio/errors');

const ORIGENES_PRODUCCION = ['https://dmi-2026.github.io'];

// Servidores locales de la web; solo se aceptan fuera de producción.
const ORIGENES_DESARROLLO = [
  'http://localhost:8092',
  'http://127.0.0.1:8092',
  'http://localhost:8095',
  'http://127.0.0.1:8095',
];

function esProduccion(env = process.env) {
  return env.NODE_ENV === 'production';
}

function origenesPermitidos(env = process.env) {
  const extra = String(env.CORS_ORIGINS || '')
    .split(',')
    .map((origen) => origen.trim())
    .filter(Boolean);
  return new Set([
    ...ORIGENES_PRODUCCION,
    ...(esProduccion(env) ? [] : ORIGENES_DESARROLLO),
    ...extra,
  ]);
}

/**
 * Falla al arrancar si la configuración de producción es peligrosa.
 * TRUST_PROXY debe declararse: detrás de un proxy inverso (Caddy en el
 * servidor de Oracle, D-11) con 0 todas las peticiones comparten la IP del
 * proxy y el rate limit bloquea a todos.
 */
function validarEntorno(env = process.env) {
  if (!esProduccion(env)) return;
  if (env.TRUST_PROXY !== '0' && env.TRUST_PROXY !== '1') {
    throw new Error(
      'TRUST_PROXY debe ser 1 (detrás de un proxy inverso como Caddy) o 0 (expuesto directo) en producción.'
    );
  }
}

function cabecerasSeguridad(req, res, next) {
  res.set({
    'X-Content-Type-Options': 'nosniff',
    'X-Frame-Options': 'DENY',
    'Referrer-Policy': 'no-referrer',
    'Permissions-Policy': 'camera=(), microphone=(), geolocation=()',
    'Cross-Origin-Resource-Policy': 'same-site',
    'Content-Security-Policy': "default-src 'none'; frame-ancestors 'none'",
  });
  if (req.secure || req.get('x-forwarded-proto') === 'https') {
    res.set('Strict-Transport-Security', 'max-age=15552000; includeSubDomains');
  }
  next();
}

function crearCors(permitidos = origenesPermitidos()) {
  return function cors(req, res, next) {
    const origen = req.get('origin');
    if (origen && permitidos.has(origen)) {
      res.set({
        'Access-Control-Allow-Origin': origen,
        'Access-Control-Allow-Headers': 'Content-Type, Authorization',
        'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
        'Access-Control-Max-Age': '600',
        Vary: 'Origin',
      });
    }
    if (req.method === 'OPTIONS') {
      if (!origen || !permitidos.has(origen)) {
        res.status(403).json({ error: 'Origen no permitido.' });
        return;
      }
      res.status(204).end();
      return;
    }
    next();
  };
}

/**
 * Límite por IP y por nombre de ruta. Es en memoria (una instancia); si el
 * servicio escala, se cambia por un almacén compartido.
 */
function crearLimitador({ max = 120, ventanaMs = 60000, nombre = 'general' } = {}) {
  const registros = new Map();

  const limpiar = setInterval(() => {
    const ahora = Date.now();
    for (const [clave, registro] of registros) {
      if (ahora - registro.inicio >= ventanaMs) registros.delete(clave);
    }
  }, Math.max(ventanaMs, 30000));
  if (typeof limpiar.unref === 'function') limpiar.unref();

  return function limitador(req, res, next) {
    const ahora = Date.now();
    const clave = `${req.ip || 'sin-ip'}|${nombre}`;
    let registro = registros.get(clave);
    if (!registro || ahora - registro.inicio >= ventanaMs) {
      registro = { inicio: ahora, cuenta: 0 };
      registros.set(clave, registro);
    }
    registro.cuenta += 1;
    if (registro.cuenta > max) {
      const espera = Math.max(1, Math.ceil((registro.inicio + ventanaMs - ahora) / 1000));
      res.set('Retry-After', String(espera));
      res.status(429).json({ error: 'Demasiadas peticiones. Intenta más tarde.' });
      return;
    }
    next();
  };
}

function manejadorNoEncontrado(req, res) {
  res.status(404).json({ error: 'Ruta no encontrada.' });
}

// Mensaje genérico por estado para todo error que no sea un AppError público.
const MENSAJES_GENERICOS = {
  400: 'Solicitud inválida.',
  401: 'No autorizado.',
  403: 'Acceso denegado.',
  404: 'No encontrado.',
  409: 'Conflicto con el estado actual.',
  429: 'Demasiadas peticiones. Intenta más tarde.',
  503: 'Servicio no disponible. Intenta más tarde.',
};

/**
 * Traduce un error a la respuesta HTTP segura. Solo un AppError con
 * `publico !== false` muestra su mensaje y su código: cualquier otro error
 * (TypeError, errores de librerías, AppError no públicos) responde un mensaje
 * genérico por estado y código 'ERROR', sin detalles internos.
 * @returns {{estado: number, cuerpo: {error: string, codigo: string}}}
 */
function respuestaDeError(error) {
  const crudo = Number(error && (error.estado || error.status || error.statusCode));
  const estado = Number.isInteger(crudo) && crudo >= 400 && crudo <= 599 ? crudo : 500;
  if (error instanceof AppError && error.publico !== false) {
    return { estado, cuerpo: { error: error.message, codigo: error.codigo } };
  }
  if (estado >= 500 && estado !== 503) {
    return { estado: 500, cuerpo: { error: 'Error interno.', codigo: 'ERROR' } };
  }
  const mensaje = MENSAJES_GENERICOS[estado] || 'Solicitud inválida.';
  return { estado, cuerpo: { error: mensaje, codigo: 'ERROR' } };
}

function manejadorErrores(error, req, res, next) {
  if (res.headersSent) {
    next(error);
    return;
  }
  const { estado, cuerpo } = respuestaDeError(error);
  if (estado >= 500 && !(error instanceof AppError)) {
    // El detalle se queda en el log del servidor; al cliente, solo lo genérico.
    console.error(`[api] ${req.method} ${req.originalUrl}: ${error && error.message}`);
  }
  res.status(estado).json(cuerpo);
}

function envolverAsync(fn) {
  return function envuelto(req, res, next) {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
}

module.exports = {
  origenesPermitidos,
  validarEntorno,
  cabecerasSeguridad,
  crearCors,
  crearLimitador,
  manejadorNoEncontrado,
  manejadorErrores,
  respuestaDeError,
  envolverAsync,
};
