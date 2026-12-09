/* Capacidades del dispositivo en la web (P1, P2, O2, O7).
 *
 * Cada una degrada con un mensaje claro si el navegador no la soporta; nunca
 * lanza una excepción sin explicar. Sin permisos de almacenamiento: la foto se
 * elige con el selector del sistema y se reduce en el propio teléfono.
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaCapacidades = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var ZONAS = [
    'Centro', 'Norte', 'Sur', 'Oriente', 'Poniente',
    'Plaza comercial', 'Periferia', 'En línea',
  ];

  // ---------------- P1 · foto ----------------

  // La foto se reduce a 1024 px y se guarda como JPEG de máximo 300 000 bytes
  // (base64 ≈ 400 000), el tope que aceptan las reglas de la nube.
  var MAXIMO_PX = 1024;
  var MAX_BYTES = 300000;
  var CALIDADES = [0.6, 0.5, 0.4];

  function fotoDisponible() {
    return typeof document !== 'undefined' && typeof FileReader === 'function';
  }

  /** Abre el selector (o la cámara con captura) y devuelve la foto reducida. */
  function elegirFoto(opciones) {
    var op = opciones || {};
    return new Promise(function (resolver, rechazar) {
      if (!fotoDisponible()) {
        rechazar(new Error('Este navegador no permite elegir fotos.'));
        return;
      }
      var entrada = document.createElement('input');
      entrada.type = 'file';
      entrada.accept = 'image/*';
      if (op.camara) entrada.capture = 'environment';
      entrada.style.display = 'none';
      document.body.appendChild(entrada);
      entrada.addEventListener('change', function () {
        var archivo = entrada.files && entrada.files[0];
        document.body.removeChild(entrada);
        if (!archivo) {
          rechazar(new Error('No se eligió ninguna foto.'));
          return;
        }
        reducir(archivo, op.maximo || MAXIMO_PX).then(resolver, rechazar);
      });
      entrada.click();
    });
  }

  var PREFIJO_JPEG = 'data:image/jpeg;base64,';

  /** Bytes reales de un data URL base64 (sin el relleno «=»). */
  function bytesDeDataUrl(dataUrl) {
    var base64 = String(dataUrl).split(',')[1] || '';
    var relleno = (base64.match(/=+$/) || [''])[0].length;
    return Math.floor((base64.length * 3) / 4) - relleno;
  }

  /**
   * Codifica con la primera calidad que deje la foto en el límite (300 000
   * bytes). `codificar(calidad)` devuelve un data URL JPEG. Si ninguna cabe,
   * lanza un error con un mensaje claro.
   */
  function ajustarPeso(codificar, calidades, limite) {
    var lista = calidades || CALIDADES;
    var tope = limite || MAX_BYTES;
    for (var i = 0; i < lista.length; i++) {
      var dataUrl = codificar(lista[i]);
      if (String(dataUrl).indexOf(PREFIJO_JPEG) !== 0) {
        throw new Error('Este navegador no pudo preparar la foto.');
      }
      var bytes = bytesDeDataUrl(dataUrl);
      if (bytes <= tope) {
        return {
          dataUrl: dataUrl,
          datos: dataUrl.slice(PREFIJO_JPEG.length),
          bytes: bytes,
          calidad: lista[i],
        };
      }
    }
    throw new Error('La foto pesa demasiado; acércate más o elige otra');
  }

  function reducir(archivo, maximo) {
    return new Promise(function (resolver, rechazar) {
      var lector = new FileReader();
      lector.onerror = function () {
        rechazar(new Error('No se pudo leer la foto.'));
      };
      lector.onload = function () {
        var imagen = new Image();
        imagen.onerror = function () {
          rechazar(new Error('Esa foto no se pudo abrir.'));
        };
        imagen.onload = function () {
          var escala = Math.min(1, maximo / Math.max(imagen.width, imagen.height));
          var ancho = Math.round(imagen.width * escala);
          var alto = Math.round(imagen.height * escala);
          var lienzo = document.createElement('canvas');
          lienzo.width = ancho;
          lienzo.height = alto;
          lienzo.getContext('2d').drawImage(imagen, 0, 0, ancho, alto);
          try {
            var foto = ajustarPeso(function (calidad) {
              return lienzo.toDataURL('image/jpeg', calidad);
            });
            foto.ancho = ancho;
            foto.alto = alto;
            resolver(foto);
          } catch (error) {
            rechazar(error);
          }
        };
        imagen.src = String(lector.result);
      };
      lector.readAsDataURL(archivo);
    });
  }

  // ---------------- P2 · ubicación ----------------

  function ubicacionDisponible() {
    return typeof navigator !== 'undefined' && !!navigator.geolocation;
  }

  /** Ubicación en primer plano, solo cuando el usuario la pide. */
  function obtenerUbicacion() {
    return new Promise(function (resolver, rechazar) {
      if (!ubicacionDisponible()) {
        rechazar(new Error('Este dispositivo no comparte ubicación. Elige una zona.'));
        return;
      }
      navigator.geolocation.getCurrentPosition(
        function (posicion) {
          resolver({
            latitud: Math.round(posicion.coords.latitude * 1000) / 1000,
            longitud: Math.round(posicion.coords.longitude * 1000) / 1000,
            precision: Math.round(posicion.coords.accuracy || 0),
          });
        },
        function (error) {
          var mensaje = 'No pudimos obtener tu ubicación. Elige una zona de la lista.';
          if (error && error.code === 1) mensaje = 'Diste permiso de ubicación denegado. Elige una zona de la lista.';
          if (error && error.code === 3) mensaje = 'La ubicación tardó demasiado. Elige una zona de la lista.';
          rechazar(new Error(mensaje));
        },
        { enableHighAccuracy: false, timeout: 8000, maximumAge: 60000 },
      );
    });
  }

  // ---------------- O2 · lector de códigos ----------------

  function qrDisponible() {
    return typeof navigator !== 'undefined' && !!navigator.mediaDevices && !!navigator.mediaDevices.getUserMedia;
  }

  /**
   * Abre la cámara y lee un código. Devuelve el texto leído.
   * Usa BarcodeDetector (Chrome/Android) y avisa si no existe.
   */
  async function escanearCodigo() {
    if (!qrDisponible()) {
      throw new Error('Este navegador no puede usar la cámara para leer códigos.');
    }
    if (typeof window.BarcodeDetector !== 'function') {
      throw new Error('Tu navegador no lee códigos de barras. Escribe el nombre del producto.');
    }
    var detector = new window.BarcodeDetector({ formats: ['ean_13', 'ean_8', 'code_128', 'qr_code', 'upc_a'] });
    var flujo = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } });
    var video = document.createElement('video');
    video.autoplay = true;
    video.muted = true;
    video.playsInline = true;
    video.srcObject = flujo;
    var caja = document.createElement('div');
    caja.className = 'qr-caja';
    caja.setAttribute('role', 'dialog');
    caja.setAttribute('aria-label', 'Lector de códigos');
    caja.innerHTML = '<p>Enfoca el código de barras del producto.</p>';
    caja.appendChild(video);
    var cerrar = document.createElement('button');
    cerrar.type = 'button';
    cerrar.className = 'btn btn-fantasma btn-sm';
    cerrar.textContent = 'Cancelar';
    caja.appendChild(cerrar);
    document.body.appendChild(caja);

    return new Promise(function (resolver, rechazar) {
      var activo = true;
      function terminar(error, texto) {
        if (!activo) return;
        activo = false;
        clearInterval(temporizador);
        flujo.getTracks().forEach(function (pista) {
          pista.stop();
        });
        if (caja.parentElement) caja.parentElement.removeChild(caja);
        if (error) rechazar(error);
        else resolver(texto);
      }
      cerrar.addEventListener('click', function () {
        terminar(new Error('Lectura cancelada.'));
      });
      var temporizador = setInterval(async function () {
        try {
          var codigos = await detector.detect(video);
          if (codigos && codigos.length) terminar(null, codigos[0].rawValue);
        } catch (error) {
          /* sigue intentando */
        }
      }, 350);
    });
  }

  // ---------------- O7 · contacto ----------------

  function whatsapp(texto) {
    var url = 'https://wa.me/?text=' + encodeURIComponent(texto || '');
    window.open(url, '_blank', 'noopener');
  }

  function llamar(telefono) {
    var limpio = String(telefono || '').replace(/[^\d+]/g, '');
    if (!limpio) return false;
    window.location.href = 'tel:' + limpio;
    return true;
  }

  return {
    zonas: ZONAS,
    foto: {
      disponible: fotoDisponible,
      elegir: elegirFoto,
      ajustarPeso: ajustarPeso,
      bytesDeDataUrl: bytesDeDataUrl,
      MAX_BYTES: MAX_BYTES,
    },
    ubicacion: { disponible: ubicacionDisponible, obtener: obtenerUbicacion },
    qr: { disponible: qrDisponible, escanear: escanearCodigo },
    contacto: { whatsapp: whatsapp, llamar: llamar },
  };
});
