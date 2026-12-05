/* Validación compartida entre la web y la API.
 *
 * Es un módulo UMD para cargarse como script de navegador, módulo ES (a través
 * de js/main.js) o `require` desde Node. Es la única fuente de verdad de las
 * reglas de longitud y formato: si cambia un límite, cambia para todos.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaValidacion = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var LIMITES = {
    nombre: { min: 2, max: 60 },
    correoMax: 254,
    contrasena: { min: 10, max: 64 },
    busquedaMax: 80,
    producto: { min: 2, max: 120 },
    tienda: { min: 2, max: 80 },
    descripcionMax: 500,
    zonaMax: 80,
    urlMax: 2048,
    precio: { min: 1, max: 10000000000 },
  };

  var COMUNES = [
    '1234567890', '123456789', 'password1', 'password123', 'qwerty123',
    'abc123456', 'iloveyou1', 'admin12345', 'cazaofertas1', 'letmein123',
  ];

  var CONTROL = /[\u0000-\u001f\u007f]/;

  function texto(valor) {
    return valor == null ? '' : String(valor);
  }

  function limpiar(valor) {
    return texto(valor).trim().replace(/\s+/g, ' ');
  }

  function recortar(valor, max) {
    var limpio = texto(valor).trim();
    return limpio.slice(0, max).trim();
  }

  function contieneControl(valor) {
    return CONTROL.test(texto(valor));
  }

  function validarCorreo(correo) {
    var limpio = texto(correo).trim();
    if (!limpio || limpio.length > LIMITES.correoMax) return 'Correo inválido.';
    if (contieneControl(limpio)) return 'Correo inválido.';
    return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(limpio) ? '' : 'Correo inválido.';
  }

  function validarContrasena(contrasena, datos) {
    var valor = texto(contrasena);
    if (valor.length < LIMITES.contrasena.min) {
      return 'La contraseña debe tener al menos ' + LIMITES.contrasena.min + ' caracteres.';
    }
    if (valor.length > LIMITES.contrasena.max) {
      return 'La contraseña no puede pasar de ' + LIMITES.contrasena.max + ' caracteres.';
    }
    if (!/[a-z]/.test(valor) || !/[A-Z]/.test(valor)) {
      return 'La contraseña debe incluir minúsculas y mayúsculas.';
    }
    if (!/[0-9]/.test(valor)) return 'La contraseña debe incluir al menos un número.';
    if (!/[^A-Za-z0-9]/.test(valor)) return 'La contraseña debe incluir al menos un símbolo.';
    if (COMUNES.indexOf(valor.toLowerCase()) !== -1) return 'Esa contraseña es demasiado común.';
    var correo = texto(datos && datos.correo).toLowerCase();
    var local = correo ? correo.split('@')[0] : '';
    if (local && local.length >= 3 && valor.toLowerCase().indexOf(local) !== -1) {
      return 'La contraseña no debe contener tu correo.';
    }
    return '';
  }

  function validarNombre(nombre) {
    var limpio = texto(nombre).trim();
    if (limpio.length < LIMITES.nombre.min) return 'Nombre inválido.';
    if (limpio.length > LIMITES.nombre.max) return 'Nombre inválido.';
    if (contieneControl(limpio)) return 'Nombre inválido.';
    return '';
  }

  function validarProducto(producto) {
    var limpio = texto(producto).trim();
    if (limpio.length < LIMITES.producto.min || limpio.length > LIMITES.producto.max) {
      return 'El producto debe tener entre ' + LIMITES.producto.min + ' y ' + LIMITES.producto.max + ' caracteres.';
    }
    if (contieneControl(limpio)) return 'El producto contiene caracteres inválidos.';
    return '';
  }

  function validarTienda(tienda) {
    var limpio = texto(tienda).trim();
    if (limpio.length < LIMITES.tienda.min || limpio.length > LIMITES.tienda.max) {
      return 'La tienda debe tener entre ' + LIMITES.tienda.min + ' y ' + LIMITES.tienda.max + ' caracteres.';
    }
    if (contieneControl(limpio)) return 'La tienda contiene caracteres inválidos.';
    return '';
  }

  function validarDescripcion(descripcion) {
    var limpio = texto(descripcion).trim();
    if (limpio.length > LIMITES.descripcionMax) {
      return 'La descripción no puede pasar de ' + LIMITES.descripcionMax + ' caracteres.';
    }
    if (contieneControl(limpio)) return 'La descripción contiene caracteres inválidos.';
    return '';
  }

  function validarZona(zona) {
    var limpio = texto(zona).trim();
    if (!limpio || limpio.length > LIMITES.zonaMax) return 'Zona inválida.';
    if (contieneControl(limpio)) return 'Zona inválida.';
    return '';
  }

  function validarMoneda(moneda) {
    return /^[A-Za-z]{3}$/.test(texto(moneda).trim()) ? '' : 'La moneda debe tener 3 letras.';
  }

  /** Solo https, longitud acotada y sin caracteres de control. */
  function validarUrlHttps(valor) {
    var limpio = texto(valor).trim();
    if (!limpio || limpio.length > LIMITES.urlMax || contieneControl(limpio)) {
      return 'URL inválida.';
    }
    try {
      return new URL(limpio).protocol === 'https:' ? '' : 'La URL debe usar https.';
    } catch (error) {
      return 'URL inválida.';
    }
  }

  function esEnteroSeguroPositivo(valor) {
    return typeof valor === 'number'
      && Number.isFinite(valor)
      && Number.isInteger(valor)
      && valor >= LIMITES.precio.min
      && valor <= LIMITES.precio.max;
  }

  function validarPrecioCentavos(valor) {
    return esEnteroSeguroPositivo(valor)
      ? ''
      : 'El precio debe ser un entero positivo en centavos.';
  }

  /** Convierte lo escrito por el usuario (pesos) a centavos, o null si no es válido. */
  function precioCentavosDesdeInput(valor) {
    var numero = Number(valor);
    if (!Number.isFinite(numero)) return null;
    if (!/^\d+(\.\d{1,2})?$/.test(texto(valor).trim())) return null;
    var centavos = Math.round(numero * 100);
    return esEnteroSeguroPositivo(centavos) ? centavos : null;
  }

  return {
    LIMITES: LIMITES,
    COMUNES: COMUNES,
    limpiar: limpiar,
    recortar: recortar,
    contieneControl: contieneControl,
    validarCorreo: validarCorreo,
    validarContrasena: validarContrasena,
    validarNombre: validarNombre,
    validarProducto: validarProducto,
    validarTienda: validarTienda,
    validarDescripcion: validarDescripcion,
    validarZona: validarZona,
    validarMoneda: validarMoneda,
    validarUrlHttps: validarUrlHttps,
    esEnteroSeguroPositivo: esEnteroSeguroPositivo,
    validarPrecioCentavos: validarPrecioCentavos,
    precioCentavosDesdeInput: precioCentavosDesdeInput,
  };
});
