/* Autenticación real de la web con Firebase Auth (REST, sin SDK externo).
 *
 * Firebase guarda el hash de la contraseña, aplica su política y sus límites
 * de intentos, y rechaza correos duplicados. Aquí solo se valida antes de
 * enviar y se traducen los errores a mensajes claros.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaAuth = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var IDENTITY = 'https://identitytoolkit.googleapis.com/v1/';
  var TOKEN = 'https://securetoken.googleapis.com/v1/token';
  var CLAVE = 'cazaofertas.auth.v1';
  var MIN = 10;
  var MAX = 64;
  var COMUNES = [
    '1234567890', '123456789', 'password1', 'password123', 'qwerty123',
    'abc123456', 'iloveyou1', 'admin12345', 'cazaofertas1', 'letmein123',
  ];
  var TIEMPO_ESPERA_MS = 10000;

  function config() {
    if (typeof window === 'undefined') return {};
    return window.CAZA_FIREBASE || {};
  }

  function configurada() {
    var cfg = config();
    return !!(cfg.apiKey && cfg.projectId);
  }

  function apiBase() {
    if (typeof window === 'undefined') return '';
    return String(window.CAZA_API_URL || '').replace(/\/$/, '');
  }

  function usarBackend() {
    return !!apiBase();
  }

  function validarCorreo(correo) {
    var texto = String(correo == null ? '' : correo).trim();
    if (!texto) return 'Escribe tu correo.';
    if (texto.length > 254) return 'El correo es demasiado largo.';
    return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(texto) ? '' : 'Escribe un correo válido.';
  }

  function validarContrasena(contrasena, datos) {
    var texto = String(contrasena == null ? '' : contrasena);
    if (texto.length < MIN) return 'La contraseña debe tener al menos ' + MIN + ' caracteres.';
    if (texto.length > MAX) return 'La contraseña no puede pasar de ' + MAX + ' caracteres.';
    if (!/[a-z]/.test(texto) || !/[A-Z]/.test(texto)) {
      return 'La contraseña debe incluir minúsculas y mayúsculas.';
    }
    if (!/[0-9]/.test(texto)) return 'La contraseña debe incluir al menos un número.';
    if (!/[^A-Za-z0-9]/.test(texto)) return 'La contraseña debe incluir al menos un símbolo.';
    if (COMUNES.indexOf(texto.toLowerCase()) !== -1) return 'Esa contraseña es demasiado común.';
    var correo = String((datos && datos.correo) || '').toLowerCase();
    if (correo && texto.toLowerCase().indexOf(correo.split('@')[0]) !== -1) {
      return 'La contraseña no debe contener tu correo.';
    }
    return '';
  }

  function fuerzaContrasena(contrasena) {
    var texto = String(contrasena == null ? '' : contrasena);
    var puntos = 0;
    if (texto.length >= 10) puntos += 1;
    if (texto.length >= 14) puntos += 1;
    if (/[a-z]/.test(texto) && /[A-Z]/.test(texto)) puntos += 1;
    if (/[0-9]/.test(texto)) puntos += 1;
    if (/[^A-Za-z0-9]/.test(texto)) puntos += 1;
    return Math.min(4, Math.max(0, puntos));
  }

  function validarNombre(nombre) {
    var texto = String(nombre == null ? '' : nombre).trim();
    if (texto.length < 2) return 'Escribe tu nombre (mínimo 2 letras).';
    if (texto.length > 60) return 'El nombre es demasiado largo.';
    return '';
  }

  function mapearError(error) {
    if (error && error.codigo === 'VALIDACION' && error.mensaje) return error.mensaje;
    var codigo = String((error && (error.codigo || error.code || error.message)) || '');
    var tabla = {
      EMAIL_EXISTS: 'Ese correo ya está registrado. Inicia sesión o recupera tu contraseña.',
      INVALID_LOGIN_CREDENTIALS: 'Correo o contraseña incorrectos.',
      INVALID_PASSWORD: 'Correo o contraseña incorrectos.',
      EMAIL_NOT_FOUND: 'No encontramos una cuenta con ese correo.',
      INVALID_EMAIL: 'Escribe un correo válido.',
      MISSING_PASSWORD: 'Escribe tu contraseña.',
      WEAK_PASSWORD: 'La contraseña es demasiado débil.',
      PASSWORD_DOES_NOT_MEET_REQUIREMENTS: 'La contraseña debe tener al menos 8 caracteres, con letras y números.',
      TOO_MANY_ATTEMPTS_TRY_LATER: 'Demasiados intentos. Espera unos minutos e intenta de nuevo.',
      OPERATION_NOT_ALLOWED: 'El acceso con correo no está habilitado en este proyecto.',
      API_KEY_INVALID: 'La configuración de acceso no es válida.',
      API_KEY_HTTP_REFERRER_BLOCKED: 'Este dominio no está autorizado para iniciar sesión. Pide que agreguen el dominio en Firebase.',
      UNAUTHORIZED_DOMAIN: 'Este dominio no está autorizado para iniciar sesión. Pide que agreguen el dominio en Firebase.',
      NETWORK: 'No pudimos conectar. Revisa tu conexión e intenta de nuevo.',
      SIN_CONFIG: 'El acceso no está configurado todavía.',
      SIN_SESION: 'Inicia sesión otra vez.',
    };
    return tabla[codigo] || 'No pudimos completar la operación. Intenta de nuevo.';
  }

  function esperar() {
    if (typeof AbortSignal !== 'undefined' && AbortSignal.timeout) {
      return AbortSignal.timeout(TIEMPO_ESPERA_MS);
    }
    return undefined;
  }

  async function pedirBackend(ruta, cuerpo, token, metodo) {
    var base = apiBase();
    if (!base) throw { codigo: 'SIN_CONFIG' };
    var respuesta;
    try {
      respuesta = await fetch(base + ruta, {
        method: metodo || 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(token ? { Authorization: 'Bearer ' + token } : {}),
        },
        body: metodo === 'GET' ? undefined : JSON.stringify(cuerpo || {}),
        signal: esperar(),
      });
    } catch (error) {
      throw { codigo: 'NETWORK' };
    }
    var datos = {};
    try {
      datos = await respuesta.json();
    } catch (error) {}
    if (!respuesta.ok) {
      throw {
        codigo: (datos && (datos.codigo || datos.error)) || 'ERROR',
        mensaje: datos && datos.error,
      };
    }
    return datos;
  }

  async function pedir(ruta, cuerpo) {
    var cfg = config();
    if (!cfg.apiKey) throw { codigo: 'SIN_CONFIG' };
    var respuesta;
    try {
      respuesta = await fetch(IDENTITY + ruta + '?key=' + encodeURIComponent(cfg.apiKey), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(cuerpo || {}),
        signal: esperar(),
      });
    } catch (error) {
      throw { codigo: 'NETWORK' };
    }
    var datos = {};
    try {
      datos = await respuesta.json();
    } catch (error) {}
    if (!respuesta.ok) {
      throw { codigo: (datos && datos.error && datos.error.message) || 'ERROR' };
    }
    return datos;
  }

  function sesionDesde(datos, extra) {
    var info = extra || {};
    return {
      idToken: datos.idToken || '',
      refreshToken: datos.refreshToken || '',
      expira: Date.now() + (Number(datos.expiresIn || 3600) * 1000),
      uid: datos.localId || info.uid || '',
      correo: datos.email || info.correo || '',
      nombre: datos.displayName || info.nombre || '',
      verificado: !!datos.emailVerified,
    };
  }

  function guardarSesion(sesion) {
    try {
      if (sesion && sesion.refreshToken) localStorage.setItem(CLAVE, JSON.stringify(sesion));
    } catch (error) {}
    return sesion;
  }

  function leerSesion() {
    try {
      var crudo = localStorage.getItem(CLAVE);
      if (!crudo) return null;
      var sesion = JSON.parse(crudo);
      if (!sesion || !sesion.refreshToken) return null;
      return sesion;
    } catch (error) {
      return null;
    }
  }

  function cerrarSesion() {
    var sesion = leerSesion();
    if (sesion && usarBackend()) {
      // Revoca el refresh token en Firebase; si falla, la sesión local se borra igual.
      pedirBackend('/api/auth/cerrar', {}, sesion.idToken).catch(function () {});
    }
    try {
      localStorage.removeItem(CLAVE);
    } catch (error) {}
  }

  async function renovar(refreshToken) {
    var cfg = config();
    if (!cfg.apiKey || !refreshToken) throw { codigo: 'SIN_CONFIG' };
    var respuesta;
    try {
      respuesta = await fetch(TOKEN + '?key=' + encodeURIComponent(cfg.apiKey), {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: 'grant_type=refresh_token&refresh_token=' + encodeURIComponent(refreshToken),
        signal: esperar(),
      });
    } catch (error) {
      throw { codigo: 'NETWORK' };
    }
    var datos = {};
    try {
      datos = await respuesta.json();
    } catch (error) {}
    if (!respuesta.ok) {
      throw { codigo: (datos && datos.error && datos.error.message) || 'ERROR' };
    }
    return {
      idToken: datos.id_token,
      refreshToken: datos.refresh_token,
      expira: Date.now() + (Number(datos.expires_in || 3600) * 1000),
      uid: datos.user_id,
    };
  }

  async function sesionValida() {
    var sesion = leerSesion();
    if (!sesion) return null;
    if (Date.now() < sesion.expira - 60000) return sesion;
    try {
      var nuevos = await renovar(sesion.refreshToken);
      var actualizada = Object.assign({}, sesion, nuevos);
      guardarSesion(actualizada);
      return actualizada;
    } catch (error) {
      cerrarSesion();
      return null;
    }
  }

  async function registrar(datos) {
    var nombre = String((datos && datos.nombre) || '').trim();
    var correo = String((datos && datos.correo) || '').trim();
    var contrasena = String((datos && datos.contrasena) || '');
    var invalido =
      validarNombre(nombre) || validarCorreo(correo) || validarContrasena(contrasena);
    if (invalido) throw { codigo: 'VALIDACION', mensaje: invalido };

    if (usarBackend()) {
      var creado = await pedirBackend('/api/auth/registro', {
        nombre: nombre,
        correo: correo,
        contrasena: contrasena,
      });
      return guardarSesion(sesionDesde(creado, { nombre: nombre, correo: correo }));
    }

    var respuesta = await pedir('accounts:signUp', {
      email: correo,
      password: contrasena,
      returnSecureToken: true,
    });
    var sesion = sesionDesde(respuesta, { nombre: nombre, correo: correo });

    if (nombre) {
      try {
        await pedir('accounts:update', {
          idToken: sesion.idToken,
          displayName: nombre,
          returnSecureToken: false,
        });
      } catch (error) {}
    }
    try {
      await pedir('accounts:sendOobCode', {
        requestType: 'VERIFY_EMAIL',
        idToken: sesion.idToken,
      });
    } catch (error) {}
    return guardarSesion(sesion);
  }

  async function iniciarSesion(datos) {
    var correo = String((datos && datos.correo) || '').trim();
    var contrasena = String((datos && datos.contrasena) || '');
    var invalido = validarCorreo(correo);
    if (invalido) throw { codigo: 'VALIDACION', mensaje: invalido };
    if (!contrasena) throw { codigo: 'VALIDACION', mensaje: 'Escribe tu contraseña.' };

    if (usarBackend()) {
      var sesion = await pedirBackend('/api/auth/login', {
        correo: correo,
        contrasena: contrasena,
      });
      return guardarSesion(sesionDesde(sesion, { correo: correo }));
    }

    var respuesta = await pedir('accounts:signInWithPassword', {
      email: correo,
      password: contrasena,
      returnSecureToken: true,
    });
    return guardarSesion(sesionDesde(respuesta, { correo: correo }));
  }

  async function recuperarContrasena(correo) {
    var limpio = String(correo || '').trim();
    var invalido = validarCorreo(limpio);
    if (invalido) throw { codigo: 'VALIDACION', mensaje: invalido };
    if (usarBackend()) {
      await pedirBackend('/api/auth/recuperar', { correo: limpio });
      return;
    }
    await pedir('accounts:sendOobCode', {
      requestType: 'PASSWORD_RESET',
      email: limpio,
    });
  }

  async function verificarCorreo() {
    var sesion = await sesionValida();
    if (!sesion) throw { codigo: 'SIN_SESION' };
    if (usarBackend()) {
      await pedirBackend('/api/auth/verificar', {}, sesion.idToken);
      return sesion;
    }
    await pedir('accounts:sendOobCode', {
      requestType: 'VERIFY_EMAIL',
      idToken: sesion.idToken,
    });
    return sesion;
  }

  /** Relee el perfil para reflejar si el correo ya se verificó. */
  async function actualizarVerificacion() {
    var sesion = await sesionValida();
    if (!sesion) return null;
    try {
      if (usarBackend()) {
        var yo = await pedirBackend('/api/auth/yo', null, sesion.idToken, 'GET');
        sesion.verificado = !!yo.correoVerificado;
        guardarSesion(sesion);
      } else {
        var datos = await pedir('accounts:lookup', { idToken: sesion.idToken });
        var usuario = datos && datos.users && datos.users[0];
        if (usuario) {
          sesion.verificado = !!usuario.emailVerified;
          sesion.nombre = usuario.displayName || sesion.nombre;
          guardarSesion(sesion);
        }
      }
    } catch (error) {}
    return sesion;
  }

  return {
    MIN,
    MAX,
    configurada,
    usarBackend,
    validarCorreo,
    validarContrasena,
    validarNombre,
    fuerzaContrasena,
    mapearError,
    registrar,
    iniciarSesion,
    recuperarContrasena,
    verificarCorreo,
    actualizarVerificacion,
    sesionGuardada: leerSesion,
    sesionValida,
    cerrarSesion,
  };
});
