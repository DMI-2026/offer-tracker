(function (App) {
  'use strict';
  var $ = App.$, esc = App.esc, avisar = App.avisar;
  var estado = App.estado, Auth = App.Auth, Producto = App.Producto, Iconos = App.Iconos;
  var I = App.intencion;
  var retomarIntencion = App.retomarIntencion;

/* ---------- Acceso (Firebase Auth) ---------- */

  var auth = $('#auth');
  var authCard = $('#auth-card');
  authCard.insertAdjacentHTML(
    'beforeend',
    '<div class="auth-pane" id="auth-pane">' +
    '<div class="auth-top"><span class="auth-logo">Caza<span>ofertas</span></span>' +
    '<button class="auth-close" id="auth-cerrar" type="button" aria-label="Cerrar acceso" data-icono="x"></button></div>' +
    '<div class="auth-scroll">' +
    '<h2 class="auth-greeting">Buenas decisiones<br>empiezan aquí.</h2>' +
    '<p class="auth-sub">Usa la misma cuenta que en la app. En la web, tus guardados y alertas se quedan en este navegador.</p>' +
    '<div class="auth-tabs"><span class="auth-pill" id="auth-pill"></span>' +
    '<button id="tab-login" class="on" type="button">Iniciar sesión</button><button id="tab-registro" type="button">Crear cuenta</button></div>' +
    '<form class="auth-form" id="form-login" novalidate>' +
    '<label class="campo-auth"><span>Correo</span><input id="login-correo" type="email" autocomplete="email" maxlength="254" placeholder="tu@correo.com"></label>' +
    '<label class="campo-auth"><span>Contraseña</span><input id="login-pass" type="password" autocomplete="current-password" maxlength="4096" placeholder="Tu contraseña"></label>' +
    '<label class="ver-pass"><input type="checkbox" id="ver-login"> Mostrar contraseña</label>' +
    '<label class="ver-pass recordar"><input type="checkbox" id="login-recordar"> Mantener sesión iniciada</label>' +
    '<p class="auth-hint">Márcala solo en tu propio dispositivo. Sin marcar, la sesión se cierra al cerrar el navegador.</p>' +
    '<p class="auth-err" id="login-err" role="status" aria-live="polite" hidden></p>' +
    '<button class="btn btn-amarillo auth-submit" type="submit">Iniciar sesión</button>' +
    '<button class="auth-link" id="btn-olvido" type="button">¿Olvidaste tu contraseña?</button>' +
    '<button class="auth-link" id="ir-registro" type="button">¿No tienes cuenta? Crea una</button>' +
    '</form>' +
    '<form class="auth-form" id="form-registro" hidden novalidate>' +
    '<label class="campo-auth"><span>Nombre</span><input id="reg-nombre" type="text" autocomplete="name" maxlength="60" placeholder="Tu nombre"></label>' +
    '<label class="campo-auth"><span>Correo</span><input id="reg-correo" type="email" autocomplete="email" maxlength="254" placeholder="tu@correo.com"></label>' +
    '<label class="campo-auth"><span>Contraseña</span><input id="reg-pass" type="password" autocomplete="new-password" minlength="10" maxlength="64" placeholder="Mínimo 10 caracteres"></label>' +
    '<div class="fuerza" id="reg-fuerza" data-nivel="0" aria-hidden="true"><span></span><span></span><span></span><span></span></div>' +
    '<label class="campo-auth"><span>Repite la contraseña</span><input id="reg-pass2" type="password" autocomplete="new-password" minlength="10" maxlength="64" placeholder="Otra vez"></label>' +
    '<label class="ver-pass"><input type="checkbox" id="ver-registro"> Mostrar contraseñas</label>' +
    '<label class="ver-pass recordar"><input type="checkbox" id="reg-recordar"> Mantener sesión iniciada</label>' +
    '<p class="auth-hint">Mínimo 10 caracteres, con mayúscula, minúscula, número y símbolo.</p>' +
    '<p class="auth-err" id="reg-err" role="status" aria-live="polite" hidden></p>' +
    '<button class="btn btn-amarillo auth-submit" type="submit">Crear cuenta</button>' +
    '<button class="auth-link" id="ir-login" type="button">Ya tengo cuenta</button>' +
    '</form>' +
    '<button class="auth-skip" id="auth-omitir" type="button">Seguir sin sesión</button>' +
    '</div></div>'
  );
  Iconos.pintar(authCard);
  var trampaAuth = Producto.crearTrampaFoco($('#auth-pane'), {
    botonCerrar: $('#auth-cerrar'),
    alCerrar: function () {
      document.body.style.overflow = '';
    },
  });

  function modoAuth(modo) {
    var registro = modo === 'registro';
    $('#form-login').hidden = registro;
    $('#form-registro').hidden = !registro;
    $('#tab-login').classList.toggle('on', !registro);
    $('#tab-registro').classList.toggle('on', registro);
    $('#auth-pill').style.transform = registro ? 'translateX(100%)' : '';
    $('#login-err').hidden = true;
    $('#reg-err').hidden = true;
  }

  function abrirAuth(modo) {
    modoAuth(modo);
    // [hidden] tiene display:none !important (#109): hay que quitarlo.
    auth.hidden = false;
    auth.classList.add('abierto');
    auth.setAttribute('aria-hidden', 'false');
    document.body.style.overflow = 'hidden';
    trampaAuth.abrir();
  }
  function cerrarAuth() {
    if (!auth.classList.contains('abierto')) return;
    trampaAuth.cerrar();
    auth.classList.remove('abierto');
    auth.hidden = true;
    auth.setAttribute('aria-hidden', 'true');
    document.body.style.overflow = '';
  }

  function cancelarAuth() {
    I.pendiente = null;
    cerrarAuth();
  }
  $('#auth-cerrar').addEventListener('click', cancelarAuth);
  auth.querySelector('.auth-bg').addEventListener('click', cancelarAuth);
  $('#auth-omitir').addEventListener('click', cancelarAuth);
  $('#tab-login').addEventListener('click', function () {
    modoAuth('login');
  });
  $('#tab-registro').addEventListener('click', function () {
    modoAuth('registro');
  });
  $('#ir-registro').addEventListener('click', function () {
    modoAuth('registro');
  });
  $('#ir-login').addEventListener('click', function () {
    modoAuth('login');
  });

  function alternarVer(casilla, campos) {
    var mostrar = casilla.checked;
    campos.forEach(function (selector) {
      var campo = $(selector);
      if (campo) campo.type = mostrar ? 'text' : 'password';
    });
  }

  function actualizarFuerza() {
    if (!Auth) return;
    var caja = $('#reg-fuerza');
    if (!caja) return;
    caja.dataset.nivel = String(Auth.fuerzaContrasena($('#reg-pass').value));
  }

  function mostrarError(id, texto) {
    var caja = $(id);
    if (!caja) return;
    caja.textContent = texto;
    caja.classList.remove('auth-ok');
    caja.hidden = false;
  }

  /** Misma caja que los errores, pero en verde: no es un fallo. */
  function mostrarExito(id, texto) {
    mostrarError(id, texto);
    var caja = $(id);
    if (caja) caja.classList.add('auth-ok');
  }

  function limpiarError(id) {
    var caja = $(id);
    if (caja) caja.hidden = true;
  }

  function sesionIniciada(sesion, mensaje) {
    estado.sesion = sesion;
    cerrarAuth();
    App.renderPerfil();
    App.renderCuenta();
    avisar(mensaje);
    if (App.cargarFavoritosNube) App.cargarFavoritosNube();
    retomarIntencion();
  }

  $('#ver-login').addEventListener('change', function () {
    alternarVer(this, ['#login-pass']);
  });
  $('#ver-registro').addEventListener('change', function () {
    alternarVer(this, ['#reg-pass', '#reg-pass2']);
  });
  $('#reg-pass').addEventListener('input', actualizarFuerza);

  $('#form-login').addEventListener('submit', async function (evento) {
    evento.preventDefault();
    if (!Auth) {
      mostrarError('#login-err', 'El acceso no está disponible.');
      return;
    }
    var correo = $('#login-correo').value.trim();
    var pass = $('#login-pass').value;
    limpiarError('#login-err');
    var invalido = Auth.validarCorreo(correo) || (!pass ? 'Escribe tu contraseña.' : '');
    if (invalido) {
      mostrarError('#login-err', invalido);
      return;
    }
    var boton = $('#form-login button[type="submit"]');
    boton.disabled = true;
    try {
      var sesion = await Auth.iniciarSesion({
        correo: correo,
        contrasena: pass,
        recordar: $('#login-recordar').checked,
      });
      sesionIniciada(sesion, 'Sesión iniciada.');
    } catch (error) {
      mostrarError('#login-err', Auth.mapearError(error));
    } finally {
      boton.disabled = false;
    }
  });

  $('#form-registro').addEventListener('submit', async function (evento) {
    evento.preventDefault();
    if (!Auth) {
      mostrarError('#reg-err', 'El acceso no está disponible.');
      return;
    }
    var nombre = $('#reg-nombre').value.trim();
    var correo = $('#reg-correo').value.trim();
    var pass = $('#reg-pass').value;
    var pass2 = $('#reg-pass2').value;
    limpiarError('#reg-err');
    var invalido =
      Auth.validarNombre(nombre) || Auth.validarCorreo(correo) || Auth.validarContrasena(pass, { correo: correo, nombre: nombre });
    if (invalido) {
      mostrarError('#reg-err', invalido);
      return;
    }
    if (pass !== pass2) {
      mostrarError('#reg-err', 'Las contraseñas no coinciden.');
      return;
    }
    var boton = $('#form-registro button[type="submit"]');
    boton.disabled = true;
    try {
      var sesion = await Auth.registrar({
        nombre: nombre,
        correo: correo,
        contrasena: pass,
        recordar: $('#reg-recordar').checked,
      });
      sesionIniciada(
        sesion,
        sesion.verificacionEnviada === false
          ? 'Cuenta creada, pero no pudimos enviar el correo de verificación. Pídelo otra vez desde tu perfil.'
          : 'Cuenta creada. Revisa tu correo para verificarla.'
      );
    } catch (error) {
      mostrarError('#reg-err', Auth.mapearError(error));
    } finally {
      boton.disabled = false;
    }
  });

  $('#btn-olvido').addEventListener('click', async function () {
    var boton = this;
    if (!Auth || boton.disabled) return;
    var correo = $('#login-correo').value.trim();
    limpiarError('#login-err');
    if (Auth.validarCorreo(correo)) {
      mostrarError('#login-err', 'Escribe tu correo para enviarte el enlace.');
      $('#login-correo').focus();
      return;
    }
    var texto = boton.textContent;
    boton.disabled = true;
    boton.textContent = 'Enviando enlace…';
    try {
      // Auth ya trata «la cuenta no existe» como éxito para no revelar correos.
      await Auth.recuperarContrasena(correo);
      mostrarExito(
        '#login-err',
        'Si hay una cuenta con ese correo, te enviamos un enlace para restablecer la contraseña. Revisa también la carpeta de spam.'
      );
    } catch (error) {
      mostrarError('#login-err', Auth.mapearError(error));
    } finally {
      boton.disabled = false;
      boton.textContent = texto;
    }
  });


  App.abrirAuth = abrirAuth; App.cerrarAuth = cerrarAuth; App.cancelarAuth = cancelarAuth;
  App.authAbierta = function () { return auth.classList.contains('abierto'); };
})(window.CazaApp);
