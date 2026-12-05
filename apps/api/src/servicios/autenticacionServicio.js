// apps/api/src/servicios/autenticacionServicio.js
// S4: el backend confía en el token verificado por Firebase, nunca en un
// usuarioId enviado por el cliente. La credencial de servicio se lee de
// FIREBASE_SERVICE_ACCOUNT_JSON (fuera del repositorio).

let adminAuth;

function obtenerAdminAuth() {
  const credencial = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  if (!credencial) {
    const error = new Error('Verificación de token no configurada');
    error.codigo = 'CONFIG';
    throw error;
  }
  if (!adminAuth) {
    try {
      const admin = require('firebase-admin');
      admin.initializeApp({
        credential: admin.credential.cert(JSON.parse(credencial)),
      });
      adminAuth = admin.auth();
    } catch (error) {
      const fallo = new Error('Configuración de Firebase inválida');
      fallo.codigo = 'CONFIG';
      throw fallo;
    }
  }
  return adminAuth;
}

async function verificarConFirebase(token) {
  const auth = obtenerAdminAuth();
  const decodificado = await auth.verifyIdToken(token, true);
  return {
    uid: decodificado.uid,
    correo: decodificado.email || '',
    correoVerificado: decodificado.email_verified === true,
  };
}

async function revocarTokens(uid) {
  if (typeof uid !== 'string' || !uid) return;
  const auth = obtenerAdminAuth();
  await auth.revokeRefreshTokens(uid);
}

// Errores de firebase-admin que indican red o servicio caído (p. ej. al
// revisar la revocación), no un token inválido. Todo lo demás es 401.
const CODIGOS_TEMPORALES = new Set([
  'app/network-error',
  'app/network-timeout',
  'auth/internal-error',
]);

function esFalloTemporal(error) {
  return !!error && CODIGOS_TEMPORALES.has(error.code);
}

/**
 * Middleware inyectable: las pruebas pasan un verificador falso y no necesitan
 * Firebase real.
 */
function middlewareVerificarToken({ verificarToken = verificarConFirebase } = {}) {
  return async function verificar(req, res, next) {
    const cabecera = req.get('authorization') || '';
    const token = cabecera.startsWith('Bearer ') ? cabecera.slice(7).trim() : '';
    if (!token) {
      res.status(401).json({ error: 'Se requiere un token de sesión.' });
      return;
    }
    try {
      req.usuario = await verificarToken(token);
      next();
    } catch (error) {
      if (error && error.codigo === 'CONFIG') {
        res.status(500).json({ error: 'Error de configuración del servidor.' });
        return;
      }
      if (esFalloTemporal(error)) {
        // No es culpa del token: el cliente no debe cerrar la sesión.
        res.status(503).json({ error: 'Servicio de autenticación no disponible.' });
        return;
      }
      res.status(401).json({ error: 'Token inválido o expirado.' });
    }
  };
}

module.exports = { middlewareVerificarToken, verificarConFirebase, revocarTokens };
