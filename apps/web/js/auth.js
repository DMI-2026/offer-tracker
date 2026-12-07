/* Autenticación real de la web con Firebase Auth (REST, sin SDK externo).
 *
 * Firebase guarda el hash de la contraseña, aplica su política y sus límites
 * de intentos, y rechaza correos duplicados. Aquí solo se valida antes de
 * enviar y se traducen los errores a mensajes claros.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica(require('./dominio/validacion.js'));
  } else {
    raiz.CazaAuth = fabrica(raiz.CazaValidacion);
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function (Validacion) {
  'use strict';

  var IDENTITY = 'https://identitytoolkit.googleapis.com/v1/';
  var TOKEN = 'https://securetoken.googleapis.com/v1/token';
  var CLAVE = 'cazaofertas.auth.v1';
  var MIN = Validacion.LIMITES.contrasena.min;
  var MAX = Validacion.LIMITES.contrasena.max;
  var TIEMPO_ESPERA_MS = 10000;
  // Tope del login: el de Firebase. El de 64 es solo para contraseñas nuevas;
  // una cuenta creada desde la consola o la app puede tener una más larga.
  var MAX_LOGIN = 4096;
  // Errores de renovación que significan que la sesión ya no sirve. Cualquier
  // otro (sin red, servidor caído) conserva la sesión guardada.
  var SESION_INVALIDA = [
    'TOKEN_EXPIRED',
    'USER_DISABLED',
    'USER_NOT_FOUND',
    'INVALID_REFRESH_TOKEN',
    'INVALID_GRANT_TYPE',
    'MISSING_REFRESH_TOKEN',
    'PROJECT_NUMBER_MISMATCH',
    'SIN_CONFIG',
  ];
  // En «olvidé mi contraseña», solo esto se trata como éxito: decir otra cosa
  // revelaría si el correo tiene cuenta o si está deshabilitada.
  var RECUPERAR_NEUTRO = ['EMAIL_NOT_FOUND', 'USER_DISABLED'];

  /** Firebase manda «CODIGO : detalle en inglés»; solo importa el código. */
  function codigoLimpio(texto) {
    return String(texto == null ? '' : texto).split(' : ')[0].trim();
  }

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
    return Validacion.validarCorreo(correo);
  }

  function validarContrasena(contrasena, datos) {
    return Validacion.validarContrasena(contrasena, datos);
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
    return Validacion.validarNombre(nombre);
  }

  function mapearError(error) {
    if (error && error.codigo === 'VALIDACION' && error.mensaje) return error.mensaje;
    var codigo = codigoLimpio(error && (error.codigo || error.code || error.message));
    var tabla = {
      EMAIL_EXISTS: 'Ese correo ya está registrado. Inicia sesión o recupera tu contraseña.',
      INVALID_LOGIN_CREDENTIALS: 'Correo o contraseña incorrectos.',
      INVALID_PASSWORD: 'Correo o contraseña incorrectos.',
      // Mismo mensaje que una contraseña incorrecta: no revela si la cuenta
      // existe o está deshabilitada.
      EMAIL_NOT_FOUND: 'Correo o contraseña incorrectos.',
      USER_DISABLED: 'Correo o contraseña incorrectos.',
      INVALID_EMAIL: 'Escribe un correo válido.',
      MISSING_PASSWORD: 'Escribe tu contraseña.',
      WEAK_PASSWORD: 'La contraseña es demasiado débil.',
      PASSWORD_DOES_NOT_MEET_REQUIREMENTS:
        'La contraseña debe tener al menos ' + MIN + ' caracteres, con mayúscula, minúscula, número y símbolo.',
      INVALID_EMAIL: 'Correo inválido.',
      TOO_MANY_ATTEMPTS_TRY_LATER: 'Demasiados intentos. Espera unos minutos e intenta de nuevo.',
      OPERATION_NOT_ALLOWED: 'El acceso con correo no está habilitado en este proyecto.',
      API_KEY_INVALID: 'La configuración de acceso no es válida.',
      API_KEY_HTTP_REFERRER_BLOCKED: 'Este dominio no está autorizado para iniciar sesión. Pide que agreguen el dominio en Firebase.',
      UNAUTHORIZED_DOMAIN: 'Este dominio no está autorizado para iniciar sesión. Pide que agreguen el dominio en Firebase.',
      NETWORK: 'No pudimos conectar. Revisa tu conexión e intenta de nuevo.',
      // Errores de la API (/api/auth/*): el limitador responde 429 sin
      // «codigo» y SIN_CONEXION cuando la API no llega a Firebase (#109).
      DEMASIADOS_INTENTOS: 'Demasiados intentos. Espera un minuto e inténtalo de nuevo.',
      SIN_CONEXION: 'No pudimos conectar con el servidor. Revisa tu conexión.',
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
      // 429 del limitador de la API: no trae «codigo» (el de Firebase sí).
      if (respuesta.status === 429 && !(datos && datos.codigo)) throw { codigo: 'DEMASIADOS_INTENTOS' };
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
        // Idioma de los correos que manda Firebase (recuperación y
        // verificación) y de la página a la que llevan sus enlaces.
        headers: { 'Content-Type': 'application/json', 'X-Firebase-Locale': 'es' },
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
      throw { codigo: codigoLimpio(datos && datos.error && datos.error.message) || 'ERROR' };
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
      recordar: !!info.recordar,
    };
  }

  /*
   * Dónde vive la sesión. Sin «Mantener sesión iniciada» va a sessionStorage:
   * se borra al cerrar el navegador y otra página del mismo origen abierta en
   * otra pestaña no la ve (en GitHub Pages el origen es compartido con los
   * demás repositorios de la organización). Con la casilla marcada va a
   * localStorage, como antes.
   */
  function almacen(nombre) {
    try {
      return typeof globalThis[nombre] === 'object' ? globalThis[nombre] : null;
    } catch (error) {
      return null;
    }
  }

  function borrarDe(nombre) {
    try {
      var destino = almacen(nombre);
      if (destino) destino.removeItem(CLAVE);
    } catch (error) {}
  }

  function guardarSesion(sesion) {
    if (!sesion || !sesion.refreshToken) return sesion;
    var destino = sesion.recordar ? 'localStorage' : 'sessionStorage';
    try {
      almacen(destino).setItem(CLAVE, JSON.stringify(sesion));
      borrarDe(sesion.recordar ? 'sessionStorage' : 'localStorage');
    } catch (error) {}
    return sesion;
  }

  function leerDe(nombre) {
    try {
      var crudo = almacen(nombre).getItem(CLAVE);
      if (!crudo) return null;
      var sesion = JSON.parse(crudo);
      return sesion && sesion.refreshToken ? sesion : null;
    } catch (error) {
      return null;
    }
  }

  function leerSesion() {
    var sesion = leerDe('sessionStorage');
    if (sesion) return sesion;
    sesion = leerDe('localStorage');
    if (sesion && !sesion.recordar) {
      // Sesión guardada antes de la casilla: nadie pidió conservarla, así que
      // pasa a sessionStorage.
      guardarSesion(sesion);
    }
    return sesion;
  }

  /**
   * Borra la sesión local al instante y, con la API, revoca los refresh
   * tokens en Firebase. El idToken guardado puede estar vencido (la API lo
   * rechazaría con 401), así que primero se renueva. Si algo falla, la sesión
   * local ya se borró; la promesa solo sirve para esperar la revocación.
   */
  function cerrarSesion() {
    var sesion = leerSesion();
    borrarDe('localStorage');
    borrarDe('sessionStorage');
    if (!sesion || !usarBackend()) return Promise.resolve();
    return tokenVigente(sesion)
      .then(function (token) {
        return pedirBackend('/api/auth/cerrar', {}, token);
      })
      .catch(function () {});
  }

  async function tokenVigente(sesion) {
    if (Date.now() < sesion.expira - 60000) return sesion.idToken;
    return (await renovar(sesion.refreshToken)).idToken;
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
      throw { codigo: codigoLimpio(datos && datos.error && datos.error.message) || 'ERROR' };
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
      if (SESION_INVALIDA.indexOf(error && error.codigo) !== -1) {
        cerrarSesion();
        return null;
      }
      // Sin red o servicio caído: se conserva la sesión; las peticiones que
      // usen el token vencido fallarán y se reintentará al volver la red.
      return sesion;
    }
  }

  async function registrar(datos) {
    var nombre = String((datos && datos.nombre) || '').trim();
    var correo = String((datos && datos.correo) || '').trim();
    var contrasena = String((datos && datos.contrasena) || '');
    var recordar = !!(datos && datos.recordar);
    var invalido =
      validarNombre(nombre) || validarCorreo(correo) || validarContrasena(contrasena, { correo: correo, nombre: nombre });
    if (invalido) throw { codigo: 'VALIDACION', mensaje: invalido };

    if (usarBackend()) {
      var creado = await pedirBackend('/api/auth/registro', {
        nombre: nombre,
        correo: correo,
        contrasena: contrasena,
      });
      return conAviso(
        guardarSesion(sesionDesde(creado, { nombre: nombre, correo: correo, recordar: recordar })),
        creado.verificacionEnviada !== false
      );
    }

    var respuesta = await pedir('accounts:signUp', {
      email: correo,
      password: contrasena,
      returnSecureToken: true,
    });
    var sesion = sesionDesde(respuesta, { nombre: nombre, correo: correo, recordar: recordar });

    if (nombre) {
      try {
        await pedir('accounts:update', {
          idToken: sesion.idToken,
          displayName: nombre,
          returnSecureToken: false,
        });
      } catch (error) {}
    }
    var enviada = true;
    try {
      await pedir('accounts:sendOobCode', {
        requestType: 'VERIFY_EMAIL',
        idToken: sesion.idToken,
      });
    } catch (error) {
      enviada = false;
    }
    return conAviso(guardarSesion(sesion), enviada);
  }

  /** Copia de la sesión con el resultado del correo de verificación (no se guarda). */
  function conAviso(sesion, enviada) {
    return Object.assign({}, sesion, { verificacionEnviada: enviada });
  }

  /** signInWithPassword no trae emailVerified: se lee del perfil. */
  async function completarPerfil(sesion) {
    try {
      var datos = await pedir('accounts:lookup', { idToken: sesion.idToken });
      var usuario = datos && datos.users && datos.users[0];
      if (usuario) {
        sesion.verificado = !!usuario.emailVerified;
        sesion.nombre = usuario.displayName || sesion.nombre;
      }
    } catch (error) {}
    return sesion;
  }

  async function iniciarSesion(datos) {
    var correo = String((datos && datos.correo) || '').trim();
    var contrasena = String((datos && datos.contrasena) || '');
    var recordar = !!(datos && datos.recordar);
    var invalido = validarCorreo(correo);
    if (invalido) throw { codigo: 'VALIDACION', mensaje: invalido };
    if (!contrasena) throw { codigo: 'VALIDACION', mensaje: 'Escribe tu contraseña.' };
    if (contrasena.length > MAX_LOGIN) throw { codigo: 'VALIDACION', mensaje: 'Correo o contraseña incorrectos.' };

    if (usarBackend()) {
      var sesion = await pedirBackend('/api/auth/login', {
        correo: correo,
        contrasena: contrasena,
      });
      return guardarSesion(sesionDesde(sesion, { correo: correo, recordar: recordar }));
    }

    var respuesta = await pedir('accounts:signInWithPassword', {
      email: correo,
      password: contrasena,
      returnSecureToken: true,
    });
    return guardarSesion(await completarPerfil(sesionDesde(respuesta, { correo: correo, recordar: recordar })));
  }

  async function recuperarContrasena(correo) {
    var limpio = String(correo || '').trim();
    var invalido = validarCorreo(limpio);
    if (invalido) throw { codigo: 'VALIDACION', mensaje: invalido };
    if (usarBackend()) {
      await pedirBackend('/api/auth/recuperar', { correo: limpio });
      return;
    }
    try {
      await pedir('accounts:sendOobCode', {
        requestType: 'PASSWORD_RESET',
        email: limpio,
      });
    } catch (error) {
      if (RECUPERAR_NEUTRO.indexOf(error && error.codigo) === -1) throw error;
    }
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
        guardarSesion(await completarPerfil(sesion));
      }
    } catch (error) {}
    return sesion;
  }

  return {
    MIN,
    MAX,
    MAX_LOGIN,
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
