/* Página de acciones de cuenta (accion.html): restablecer la contraseña,
 * verificar el correo y recuperar un correo cambiado.
 *
 * Firebase manda en sus correos un enlace con ?mode=…&oobCode=…. Por defecto
 * abre su propia página (en inglés y sin el estilo de la app); con la «URL de
 * acción personalizada» de la consola apunta aquí. Esta página aplica la misma
 * política de contraseñas que el registro, cosa que la de Firebase no hace
 * mientras la Password policy del proyecto no esté activa.
 *
 * La lógica vive en crearAccion() y devuelve «vistas» (objetos simples) para
 * poder probarla sin navegador; iniciar() solo las dibuja.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica(require('./dominio/validacion.js'));
  } else {
    raiz.CazaAccion = fabrica(raiz.CazaValidacion);
    if (typeof document !== 'undefined') {
      raiz.CazaAccion.iniciar(document, raiz);
    }
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function (Validacion) {
  'use strict';

  var IDENTITY = 'https://identitytoolkit.googleapis.com/v1/';
  var MODOS = ['resetPassword', 'verifyEmail', 'recoverEmail', 'verifyAndChangeEmail'];

  function codigoLimpio(texto) {
    return String(texto == null ? '' : texto).split(' : ')[0].trim();
  }

  /** Lee mode y oobCode de la URL; el resto de parámetros se ignora. */
  function leerParametros(busqueda) {
    var params = new URLSearchParams(String(busqueda || ''));
    return {
      modo: params.get('mode') || '',
      codigo: params.get('oobCode') || '',
    };
  }

  function mensajeError(codigo, modo) {
    var limpio = codigoLimpio(codigo);
    if (limpio === 'EXPIRED_OOB_CODE' || limpio === 'INVALID_OOB_CODE') {
      return modo === 'resetPassword'
        ? 'Este enlace ya venció o ya se usó. Pide uno nuevo con «¿Olvidaste tu contraseña?».'
        : 'Este enlace ya venció o ya se usó. Pide uno nuevo desde tu perfil.';
    }
    if (limpio === 'USER_DISABLED' || limpio === 'USER_NOT_FOUND' || limpio === 'EMAIL_NOT_FOUND') {
      return 'Esta cuenta ya no está disponible.';
    }
    if (limpio === 'WEAK_PASSWORD' || limpio === 'PASSWORD_DOES_NOT_MEET_REQUIREMENTS') {
      return (
        'La contraseña debe tener al menos ' +
        Validacion.LIMITES.contrasena.min +
        ' caracteres, con mayúscula, minúscula, número y símbolo.'
      );
    }
    if (limpio === 'TOO_MANY_ATTEMPTS_TRY_LATER') {
      return 'Demasiados intentos. Espera unos minutos e intenta de nuevo.';
    }
    if (limpio === 'NETWORK') return 'No pudimos conectar. Revisa tu conexión e intenta de nuevo.';
    if (limpio === 'SIN_CONFIG') return 'El acceso no está configurado todavía.';
    return 'No pudimos completar la operación. Intenta de nuevo.';
  }

  function error(texto) {
    return { vista: 'error', titulo: 'No se pudo completar', texto: texto };
  }

  function listo(titulo, texto) {
    return { vista: 'listo', titulo: titulo, texto: texto };
  }

  function crearAccion(opciones) {
    var fetchFn = opciones.fetch;
    var apiKey = opciones.apiKey || '';

    async function pedir(ruta, cuerpo) {
      if (!apiKey) throw { codigo: 'SIN_CONFIG' };
      var respuesta;
      try {
        respuesta = await fetchFn(IDENTITY + ruta + '?key=' + encodeURIComponent(apiKey), {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'X-Firebase-Locale': 'es' },
          body: JSON.stringify(cuerpo),
        });
      } catch (e) {
        throw { codigo: 'NETWORK' };
      }
      var datos = {};
      try {
        datos = await respuesta.json();
      } catch (e) {}
      if (!respuesta.ok) {
        throw { codigo: codigoLimpio(datos && datos.error && datos.error.message) || 'ERROR' };
      }
      return datos;
    }

    /** Primer paso al abrir el enlace: decide qué mostrar. */
    async function preparar(params) {
      if (MODOS.indexOf(params.modo) === -1 || !params.codigo) {
        return error('El enlace está incompleto. Ábrelo de nuevo desde el correo.');
      }
      try {
        if (params.modo === 'resetPassword') {
          // Sin newPassword solo comprueba el código y devuelve el correo.
          var datos = await pedir('accounts:resetPassword', { oobCode: params.codigo });
          return { vista: 'contrasena', correo: datos.email || '' };
        }
        var aplicado = await pedir('accounts:update', { oobCode: params.codigo });
        if (params.modo === 'verifyEmail') {
          return listo('Correo verificado', 'Ya puedes publicar reportes y guardar alertas.');
        }
        if (params.modo === 'recoverEmail') {
          return listo(
            'Recuperamos tu correo',
            'Tu cuenta vuelve a usar ' +
              (aplicado.email || 'tu correo anterior') +
              '. Si no pediste el cambio, restablece tu contraseña.'
          );
        }
        return listo('Correo actualizado', 'Inicia sesión con tu correo nuevo.');
      } catch (e) {
        return error(mensajeError(e && e.codigo, params.modo));
      }
    }

    /** Guarda la contraseña nueva con la política de la app. */
    async function guardarContrasena(params, correo, nueva, repetida) {
      var invalido = Validacion.validarContrasena(nueva, { correo: correo });
      if (invalido) return { vista: 'contrasena', correo: correo, aviso: invalido };
      if (nueva !== repetida) {
        return { vista: 'contrasena', correo: correo, aviso: 'Las contraseñas no coinciden.' };
      }
      try {
        await pedir('accounts:resetPassword', { oobCode: params.codigo, newPassword: nueva });
        return listo('Contraseña actualizada', 'Ya puedes iniciar sesión con tu contraseña nueva.');
      } catch (e) {
        var codigo = e && e.codigo;
        if (codigo === 'WEAK_PASSWORD' || codigo === 'PASSWORD_DOES_NOT_MEET_REQUIREMENTS') {
          return { vista: 'contrasena', correo: correo, aviso: mensajeError(codigo, params.modo) };
        }
        return error(mensajeError(codigo, params.modo));
      }
    }

    return { preparar: preparar, guardarContrasena: guardarContrasena };
  }

  /* ---------- Navegador ---------- */

  function iniciar(doc, ventana) {
    var $ = function (id) {
      return doc.getElementById(id);
    };
    var cfg = ventana.CAZA_FIREBASE || {};
    var accion = crearAccion({ fetch: ventana.fetch.bind(ventana), apiKey: cfg.apiKey });
    var params = leerParametros(ventana.location.search);
    var correoActual = '';

    function mostrar(estado) {
      $('cargando').hidden = estado.vista !== 'cargando';
      $('form-contrasena').hidden = estado.vista !== 'contrasena';
      $('resultado').hidden = estado.vista !== 'listo' && estado.vista !== 'error';
      if (estado.vista === 'contrasena') {
        correoActual = estado.correo;
        $('para-correo').textContent = estado.correo;
        var aviso = $('aviso');
        aviso.textContent = estado.aviso || '';
        aviso.hidden = !estado.aviso;
        if (!estado.aviso) $('nueva').focus();
      }
      if (estado.vista === 'listo' || estado.vista === 'error') {
        var caja = $('resultado');
        caja.classList.toggle('es-error', estado.vista === 'error');
        $('resultado-titulo').textContent = estado.titulo;
        $('resultado-texto').textContent = estado.texto;
        $('resultado-titulo').focus();
      }
    }

    $('ver').addEventListener('change', function () {
      var tipo = this.checked ? 'text' : 'password';
      $('nueva').type = tipo;
      $('repetida').type = tipo;
    });

    $('nueva').addEventListener('input', function () {
      var texto = this.value;
      var puntos = 0;
      if (texto.length >= 10) puntos++;
      if (texto.length >= 14) puntos++;
      if (/[a-z]/.test(texto) && /[A-Z]/.test(texto)) puntos++;
      if (/[0-9]/.test(texto)) puntos++;
      if (/[^A-Za-z0-9]/.test(texto)) puntos++;
      $('fuerza').dataset.nivel = String(Math.min(4, puntos));
    });

    $('form-contrasena').addEventListener('submit', async function (evento) {
      evento.preventDefault();
      var boton = $('guardar');
      if (boton.disabled) return;
      boton.disabled = true;
      boton.textContent = 'Guardando…';
      try {
        mostrar(await accion.guardarContrasena(params, correoActual, $('nueva').value, $('repetida').value));
      } finally {
        boton.disabled = false;
        boton.textContent = 'Guardar contraseña';
      }
    });

    mostrar({ vista: 'cargando' });
    accion.preparar(params).then(mostrar);
  }

  return {
    leerParametros: leerParametros,
    mensajeError: mensajeError,
    crearAccion: crearAccion,
    iniciar: iniciar,
  };
});
