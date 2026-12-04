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

const IDENTITY = 'https://identitytoolkit.googleapis.com/v1/';
const MAX_CORREO = 254;
const MIN_PASS = 10;
const MAX_PASS = 64;
const COMUNES = ['1234567890', '123456789', 'password1', 'password123', 'qwerty123', 'abc123456', 'iloveyou1', 'admin12345', 'cazaofertas1', 'letmein123'];
const MAX_NOMBRE = 60;

function validarCorreo(correo) {
  const texto = String(correo || '').trim();
  if (!texto || texto.length > MAX_CORREO) return 'Correo inválido.';
  return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(texto) ? '' : 'Correo inválido.';
}

function validarContrasena(contrasena) {
  const texto = String(contrasena || '');
  if (texto.length < MIN_PASS) return `La contraseña debe tener al menos ${MIN_PASS} caracteres.`;
  if (texto.length > MAX_PASS) return `La contraseña no puede pasar de ${MAX_PASS} caracteres.`;
  if (!/[a-z]/.test(texto) || !/[A-Z]/.test(texto)) {
    return 'La contraseña debe incluir minúsculas y mayúsculas.';
  }
  if (!/[0-9]/.test(texto)) return 'La contraseña debe incluir al menos un número.';
  if (!/[^A-Za-z0-9]/.test(texto)) return 'La contraseña debe incluir al menos un símbolo.';
  if (COMUNES.indexOf(texto.toLowerCase()) !== -1) return 'Esa contraseña es demasiado común.';
  return '';
}

function validarNombre(nombre) {
  const texto = String(nombre || '').trim();
  if (texto.length < 2 || texto.length > MAX_NOMBRE) return 'Nombre inválido.';
  return '';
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
        headers: { 'Content-Type': 'application/json' },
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
      const codigo = (datos && datos.error && datos.error.message) || 'ERROR_AUTH';
      const error = new Error('No se pudo completar el acceso.');
      error.codigo = codigo;
      error.estado = codigo === 'EMAIL_EXISTS' ? 409 : codigo === 'TOO_MANY_ATTEMPTS_TRY_LATER' ? 429 : 401;
      throw error;
    }
    return datos;
  }

  function responderError(res, error) {
    const estado = Number(error && error.estado) || 400;
    res.status(estado).json({
      error:
        estado >= 400 && estado < 500 && estado !== 401
          ? 'Solicitud inválida.'
          : 'No se pudo completar el acceso.',
      codigo: (error && error.codigo) || 'ERROR',
    });
  }

  router.post(
    '/registro',
    envolverAsync(async (req, res) => {
      const nombre = String((req.body && req.body.nombre) || '').trim();
      const correo = String((req.body && req.body.correo) || '').trim();
      const contrasena = String((req.body && req.body.contrasena) || '');
      const invalido = validarNombre(nombre) || validarCorreo(correo) || validarContrasena(contrasena);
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
        try {
          await identity('accounts:sendOobCode', {
            requestType: 'VERIFY_EMAIL',
            idToken: creado.idToken,
          });
        } catch (error) {}
        res.status(201).json({
          idToken: creado.idToken,
          refreshToken: creado.refreshToken,
          expiresIn: creado.expiresIn,
          localId: creado.localId,
          email: creado.email || correo,
          displayName: nombre,
          emailVerified: false,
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
      if (validarCorreo(correo) || !contrasena) {
        res.status(400).json({ error: 'Correo o contraseña inválidos.', codigo: 'VALIDACION' });
        return;
      }
      try {
        const sesion = await identity('accounts:signInWithPassword', {
          email: correo,
          password: contrasena,
          returnSecureToken: true,
        });
        res.json({
          idToken: sesion.idToken,
          refreshToken: sesion.refreshToken,
          expiresIn: sesion.expiresIn,
          localId: sesion.localId,
          email: sesion.email || correo,
          displayName: sesion.displayName || '',
          emailVerified: !!sesion.emailVerified,
        });
      } catch (error) {
        if (error && (error.codigo === 'EMAIL_NOT_FOUND' || error.codigo === 'INVALID_PASSWORD' || error.codigo === 'INVALID_LOGIN_CREDENTIALS')) {
          error.codigo = 'INVALID_LOGIN_CREDENTIALS';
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
      } catch (error) {}
      // Misma respuesta exista o no la cuenta (no revela correos).
      res.json({ mensaje: 'Si el correo existe, enviamos el enlace.' });
    })
  );

  router.get('/yo', requerirToken, (req, res) => {
    res.json({
      uid: req.usuario.uid,
      correo: req.usuario.correo,
      correoVerificado: !!req.usuario.correoVerificado,
    });
  });

  router.post(
    '/verificar',
    requerirToken,
    envolverAsync(async (req, res) => {
      const cabecera = req.get('authorization') || '';
      const token = cabecera.startsWith('Bearer ') ? cabecera.slice(7).trim() : '';
      try {
        await identity('accounts:sendOobCode', { requestType: 'VERIFY_EMAIL', idToken: token });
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
