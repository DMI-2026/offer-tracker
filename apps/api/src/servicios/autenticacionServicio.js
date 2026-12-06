// apps/api/src/servicios/autenticacionServicio.js
// S4: el backend confía en el token verificado por Firebase, nunca en un
// usuarioId enviado por el cliente. La credencial de servicio se lee de
// FIREBASE_SERVICE_ACCOUNT_JSON (fuera del repositorio) en src/firebaseAdmin.js,
// que comparte la misma app con Firestore.
const { obtenerAuth } = require('../firebaseAdmin');

function obtenerAdminAuth() {
  return obtenerAuth();
}

/**
 * Verifica el ID token revisando la revocación. `auth` solo se inyecta en
 * pruebas; por defecto es el cliente de firebase-admin.
 */
async function verificarConFirebase(token, { auth = obtenerAdminAuth() } = {}) {
  const decodificado = await auth.verifyIdToken(token, true);
  return {
    uid: decodificado.uid,
    correo: decodificado.email || '',
    correoVerificado: decodificado.email_verified === true,
  };
}

async function revocarTokens(uid, { auth } = {}) {
  if (typeof uid !== 'string' || !uid) return;
  await (auth || obtenerAdminAuth()).revokeRefreshTokens(uid);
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

module.exports = { middlewareVerificarToken, verificarConFirebase, revocarTokens, obtenerAdminAuth };
