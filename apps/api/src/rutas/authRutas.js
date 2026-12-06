// apps/api/src/rutas/authRutas.js
// Puente de autenticación: la web puede hablar con este backend en vez de
// llamar directo a Google. Firebase sigue siendo quien guarda el hash de la
// contraseña y aplica sus límites; aquí se valida, se limita y se normaliza.
const { Router } = require('express');
const {
  middlewareVerificarToken,
  revocarTokens,
} = require('../servicios/autenticacionServicio');
const { envolverAsync } = require('../seguridad');
const {
  validarCorreo,
  validarContrasena,
  validarNombre,
} = require('../dominio/validacion');

const IDENTITY = 'https://identitytoolkit.googleapis.com/v1/';

// Únicos códigos que el cliente puede ver. Cualquier otro código de Firebase
// (OPERATION_NOT_ALLOWED, SIN_CONFIG, USER_DISABLED…) revelaría detalles
// internos o de la cuenta, así que sale como 'ERROR'.
const CODIGOS_PUBLICOS = new Set([
  'VALIDACION',
  'INVALID_LOGIN_CREDENTIALS',
  'EMAIL_EXISTS',
  'WEAK_PASSWORD',
  'PASSWORD_DOES_NOT_MEET_REQUIREMENTS',
  'TOO_MANY_ATTEMPTS_TRY_LATER',
  'SIN_CONEXION',
]);

// En login, cualquiera de estos significa "no puedes entrar con eso" y se
// responde igual, para no revelar si la cuenta existe o está deshabilitada.
const CODIGOS_LOGIN_FALLIDO = new Set([
  'EMAIL_NOT_FOUND',
  'INVALID_PASSWORD',
  'INVALID_LOGIN_CREDENTIALS',
  'USER_DISABLED',
]);

// En «olvidé mi contraseña», solo esto se responde como éxito: cualquier otro
// error (sin red, sin configuración, cuota) se informa en vez de fingir que
// el enlace salió.
const CODIGOS_RECUPERAR_NEUTROS = new Set(['EMAIL_NOT_FOUND', 'USER_DISABLED']);

// Tope del login: el de Firebase. El de 64 solo aplica a contraseñas nuevas.
const MAX_CONTRASENA_LOGIN = 4096;

const ESTADOS_FIREBASE = {
  EMAIL_EXISTS: 409,
  TOO_MANY_ATTEMPTS_TRY_LATER: 429,
  WEAK_PASSWORD: 400,
  PASSWORD_DOES_NOT_MEET_REQUIREMENTS: 400,
};

/** Firebase manda «CODIGO : detalle en inglés»; solo importa el código. */
function codigoLimpio(mensaje) {
  return String(mensaje || '').split(' : ')[0].trim();
}

function tokenDe(req) {
  const cabecera = req.get('authorization') || '';
  return cabecera.startsWith('Bearer ') ? cabecera.slice(7).trim() : '';
}

function crearAuthRutas({
  verificarToken,
  fetchFn = globalThis.fetch,
  apiKey = process.env.FIREBASE_WEB_API_KEY || '',
  revocar = revocarTokens,
} = {}) {
  const router = Router();
  const requerirToken = middlewareVerificarToken({ verificarToken });

  async function identity(ruta, cuerpo) {
    if (!apiKey) {
      const error = new Error('Autenticación no configurada.');
      error.estado = 503;
      error.codigo = 'SIN_CONFIG';
      throw error;
    }
    let respuesta;
    try {
      respuesta = await fetchFn(`${IDENTITY}${ruta}?key=${encodeURIComponent(apiKey)}`, {
        method: 'POST',
        // Idioma de los correos de Firebase y de la página de sus enlaces.
        headers: { 'Content-Type': 'application/json', 'X-Firebase-Locale': 'es' },
        body: JSON.stringify(cuerpo || {}),
        signal: AbortSignal.timeout(10000),
      });
    } catch (error) {
      const fallo = new Error('Sin conexión con el servicio de acceso.');
      fallo.estado = 503;
      fallo.codigo = 'SIN_CONEXION';
      throw fallo;
    }
    let datos = {};
    try {
      datos = await respuesta.json();
    } catch (error) {}
    if (!respuesta.ok) {
      const codigo = codigoLimpio(datos && datos.error && datos.error.message) || 'ERROR_AUTH';
      const error = new Error('No se pudo completar el acceso.');
      error.codigo = codigo;
      error.estado = ESTADOS_FIREBASE[codigo] || 401;
      throw error;
    }
    return datos;
  }

  /** Perfil actual en Firebase (emailVerified no viene en el login ni se actualiza en el token). */
  async function perfil(idToken) {
    try {
      const datos = await identity('accounts:lookup', { idToken });
      return (datos && Array.isArray(datos.users) && datos.users[0]) || null;
    } catch (error) {
      return null;
    }
  }

  function responderError(res, error) {
    const estado = Number(error && error.estado) || 400;
    res.status(estado).json({
      error:
        estado >= 400 && estado < 500 && estado !== 401
          ? 'Solicitud inválida.'
          : 'No se pudo completar el acceso.',
      codigo: CODIGOS_PUBLICOS.has(error && error.codigo) ? error.codigo : 'ERROR',
    });
  }

  router.post(
    '/registro',
    envolverAsync(async (req, res) => {
      const nombre = String((req.body && req.body.nombre) || '').trim();
      const correo = String((req.body && req.body.correo) || '').trim();
      const contrasena = String((req.body && req.body.contrasena) || '');
      const invalido = validarNombre(nombre) || validarCorreo(correo) || validarContrasena(contrasena, { correo });
      if (invalido) {
        res.status(400).json({ error: invalido, codigo: 'VALIDACION' });
        return;
      }
      try {
        const creado = await identity('accounts:signUp', {
          email: correo,
          password: contrasena,
          returnSecureToken: true,
        });
        try {
          await identity('accounts:update', {
            idToken: creado.idToken,
            displayName: nombre,
            returnSecureToken: false,
          });
        } catch (error) {}
        let verificacionEnviada = true;
        try {
          await identity('accounts:sendOobCode', {
            requestType: 'VERIFY_EMAIL',
            idToken: creado.idToken,
          });
        } catch (error) {
          verificacionEnviada = false;
          console.error(`[api] verificación de correo no enviada: ${error && error.codigo}`);
        }
        res.status(201).json({
          idToken: creado.idToken,
          refreshToken: creado.refreshToken,
          expiresIn: creado.expiresIn,
          localId: creado.localId,
          email: creado.email || correo,
          displayName: nombre,
          emailVerified: false,
          verificacionEnviada,
        });
      } catch (error) {
        responderError(res, error);
      }
    })
  );

  router.post(
    '/login',
    envolverAsync(async (req, res) => {
      const correo = String((req.body && req.body.correo) || '').trim();
      const contrasena = String((req.body && req.body.contrasena) || '');
      if (validarCorreo(correo) || !contrasena || contrasena.length > MAX_CONTRASENA_LOGIN) {
        res.status(400).json({ error: 'Correo o contraseña inválidos.', codigo: 'VALIDACION' });
        return;
      }
      try {
        const sesion = await identity('accounts:signInWithPassword', {
          email: correo,
          password: contrasena,
          returnSecureToken: true,
        });
        const usuario = await perfil(sesion.idToken);
        res.json({
          idToken: sesion.idToken,
          refreshToken: sesion.refreshToken,
          expiresIn: sesion.expiresIn,
          localId: sesion.localId,
          email: sesion.email || correo,
          displayName: (usuario && usuario.displayName) || sesion.displayName || '',
          emailVerified: !!(usuario ? usuario.emailVerified : sesion.emailVerified),
        });
      } catch (error) {
        if (error && CODIGOS_LOGIN_FALLIDO.has(error.codigo)) {
          error.codigo = 'INVALID_LOGIN_CREDENTIALS';
          error.estado = 401;
        }
        responderError(res, error);
      }
    })
  );

  router.post(
    '/recuperar',
    envolverAsync(async (req, res) => {
      const correo = String((req.body && req.body.correo) || '').trim();
      if (validarCorreo(correo)) {
        res.status(400).json({ error: 'Correo inválido.', codigo: 'VALIDACION' });
        return;
      }
      try {
        await identity('accounts:sendOobCode', { requestType: 'PASSWORD_RESET', email: correo });
      } catch (error) {
        if (!CODIGOS_RECUPERAR_NEUTROS.has(error && error.codigo)) {
          // Se registra el código, nunca el correo.
          console.error(`[api] recuperación no enviada: ${error && error.codigo}`);
          responderError(res, error);
          return;
        }
      }
      // Misma respuesta exista o no la cuenta (no revela correos).
      res.json({ mensaje: 'Si el correo existe, enviamos el enlace.' });
    })
  );

  router.get(
    '/yo',
    requerirToken,
    envolverAsync(async (req, res) => {
      // El claim email_verified del token no cambia hasta renovarlo; el
      // perfil sí. Si Firebase no responde, se usa el del token.
      const usuario = await perfil(tokenDe(req));
      res.json({
        uid: req.usuario.uid,
        correo: req.usuario.correo,
        correoVerificado: !!(usuario ? usuario.emailVerified : req.usuario.correoVerificado),
      });
    })
  );

  router.post(
    '/verificar',
    requerirToken,
    envolverAsync(async (req, res) => {
      try {
        await identity('accounts:sendOobCode', { requestType: 'VERIFY_EMAIL', idToken: tokenDe(req) });
        res.json({ mensaje: 'Correo de verificación enviado.' });
      } catch (error) {
        responderError(res, error);
      }
    })
  );

  router.post(
    '/cerrar',
    requerirToken,
    envolverAsync(async (req, res) => {
      try {
        await revocar(req.usuario.uid);
      } catch (error) {}
      res.json({ mensaje: 'Sesión cerrada.' });
    })
  );

  return router;
}

module.exports = { crearAuthRutas };
