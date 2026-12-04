// apps/api/src/seguridad.js
// Middlewares propios (sin dependencias extra): cabeceras, CORS por lista,
// límite de peticiones en memoria y manejo de errores sin filtrar detalles.

const ORIGENES_POR_DEFECTO = [
  'https://dmi-2026.github.io',
  'http://localhost:8092',
  'http://127.0.0.1:8092',
  'http://localhost:8095',
  'http://127.0.0.1:8095',
];

function origenesPermitidos() {
  const extra = String(process.env.CORS_ORIGINS || '')
    .split(',')
    .map((origen) => origen.trim())
    .filter(Boolean);
  return new Set([...ORIGENES_POR_DEFECTO, ...extra]);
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

function manejadorErrores(error, req, res, next) {
  if (res.headersSent) {
    next(error);
    return;
  }
  const estado = Number((error && (error.estado || error.status || error.statusCode))) || 500;
  if (estado >= 500) {
    console.error(`[api] ${req.method} ${req.originalUrl}: ${error && error.message}`);
    res.status(500).json({ error: 'Error interno.' });
    return;
  }
  res.status(estado).json({ error: 'Solicitud inválida.' });
}

function envolverAsync(fn) {
  return function envuelto(req, res, next) {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
}

module.exports = {
  cabecerasSeguridad,
  crearCors,
  crearLimitador,
  manejadorNoEncontrado,
  manejadorErrores,
  envolverAsync,
};
