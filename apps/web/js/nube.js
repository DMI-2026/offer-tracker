/* Sincronización con Cloud Firestore por REST.
 *
 * F2 / S4: favoritos, alertas y reportes viven en la nube y cada quien solo ve
 * lo suyo (las reglas de apps/mobile/firestore.rules exigen uid propio). La web
 * no usa el SDK de Firebase para no cargar 200 KB: habla con la API REST con el
 * idToken que ya administra CazaAuth.
 *
 * Si no hay sesión o la red falla, devuelve null y la app sigue con el
 * almacenamiento local (nunca se rompe la vista).
 */
(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica();
  } else {
    raiz.CazaNube = fabrica();
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var ESPERA_MS = 8000;

  function config() {
    var cfg = (typeof window !== 'undefined' && window.CAZA_FIREBASE) || {};
    return { proyecto: cfg.projectId || '', clave: cfg.apiKey || '' };
  }

  function base() {
    var cfg = config();
    return (
      'https://firestore.googleapis.com/v1/projects/' +
      encodeURIComponent(cfg.proyecto) +
      '/databases/(default)/documents'
    );
  }

  function disponible() {
    var cfg = config();
    return !!(cfg.proyecto && cfg.clave && typeof fetch === 'function');
  }

  /** Sesión con idToken vigente, o null. */
  async function sesion() {
    var Auth = typeof window !== 'undefined' ? window.CazaAuth : null;
    if (!Auth) return null;
    try {
      return await Auth.sesionValida();
    } catch (error) {
      return null;
    }
  }

  function esperar() {
    if (typeof AbortController !== 'function') return undefined;
    var control = new AbortController();
    setTimeout(function () {
      control.abort();
    }, ESPERA_MS);
    return control.signal;
  }

  // --- conversión entre objetos JS y el formato de valores de Firestore ---

  function aValor(valor) {
    if (valor === null || valor === undefined) return { nullValue: null };
    if (typeof valor === 'boolean') return { booleanValue: valor };
    if (typeof valor === 'number') {
      return Number.isInteger(valor)
        ? { integerValue: String(valor) }
        : { doubleValue: valor };
    }
    if (Array.isArray(valor)) return { arrayValue: { values: valor.map(aValor) } };
    if (typeof valor === 'object') return { mapValue: { fields: aCampos(valor) } };
    return { stringValue: String(valor) };
  }

  function aCampos(objeto) {
    var campos = {};
    Object.keys(objeto || {}).forEach(function (clave) {
      campos[clave] = aValor(objeto[clave]);
    });
    return campos;
  }

  function deValor(valor) {
    if (!valor || typeof valor !== 'object') return null;
    if ('nullValue' in valor) return null;
    if ('booleanValue' in valor) return valor.booleanValue;
    if ('integerValue' in valor) return Number(valor.integerValue);
    if ('doubleValue' in valor) return Number(valor.doubleValue);
    if ('stringValue' in valor) return valor.stringValue;
    if ('arrayValue' in valor) return (valor.arrayValue.values || []).map(deValor);
    if ('mapValue' in valor) return deCampos(valor.mapValue.fields || {});
    return null;
  }

  function deCampos(campos) {
    var objeto = {};
    Object.keys(campos || {}).forEach(function (clave) {
      objeto[clave] = deValor(campos[clave]);
    });
    return objeto;
  }

  function documentoALista(doc) {
    var id = String(doc.name || '').split('/').pop();
    return Object.assign({ id: id }, deCampos(doc.fields || {}));
  }

  async function pedir(ruta, opciones, token) {
    var respuesta = await fetch(ruta, Object.assign({
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer ' + token,
      },
      signal: esperar(),
    }, opciones || {}));
    if (!respuesta.ok) {
      var detalle = '';
      try {
        detalle = await respuesta.text();
      } catch (error) {}
      throw { codigo: 'NUBE', estado: respuesta.status, detalle: detalle };
    }
    if (respuesta.status === 204) return {};
    return respuesta.json();
  }

  /** Lista los documentos de una colección filtrando por el uid del usuario. */
  async function listar(coleccion) {
    if (!disponible()) return null;
    var s = await sesion();
    if (!s || !s.uid) return null;
    var consulta = {
      structuredQuery: {
        from: [{ collectionId: coleccion }],
        where: {
          fieldFilter: {
            field: { fieldPath: 'uid' },
            op: 'EQUAL',
            value: { stringValue: s.uid },
          },
        },
        limit: 100,
      },
    };
    try {
      var datos = await pedir(base() + ':runQuery', {
        method: 'POST',
        body: JSON.stringify(consulta),
      }, s.idToken);
      return (datos || [])
        .filter(function (fila) {
          return fila && fila.document;
        })
        .map(function (fila) {
          return documentoALista(fila.document);
        });
    } catch (error) {
      return null;
    }
  }

  /** Crea o reemplaza un documento (el id lo decide la app). */
  async function guardar(coleccion, id, datos) {
    if (!disponible()) return null;
    var s = await sesion();
    if (!s || !s.uid) return null;
    var ruta = base() + '/' + encodeURIComponent(coleccion) + '/' + encodeURIComponent(id);
    var cuerpo = { fields: aCampos(Object.assign({ uid: s.uid }, datos)) };
    try {
      var respuesta = await pedir(ruta, {
        method: 'PATCH',
        body: JSON.stringify(cuerpo),
      }, s.idToken);
      return documentoALista(respuesta);
    } catch (error) {
      return null;
    }
  }

  /** Lee un documento por id (null si no existe, no hay sesión o falla la red). */
  async function leer(coleccion, id) {
    if (!disponible()) return null;
    var s = await sesion();
    if (!s || !s.uid) return null;
    try {
      var doc = await pedir(
        base() + '/' + encodeURIComponent(coleccion) + '/' + encodeURIComponent(id),
        { method: 'GET' },
        s.idToken,
      );
      return documentoALista(doc);
    } catch (error) {
      return null;
    }
  }

  /** uid de la sesión vigente, o null (para armar ids de ranura {uid}_N). */
  async function uid() {
    if (!disponible()) return null;
    var s = await sesion();
    return s && s.uid ? s.uid : null;
  }

  async function borrar(coleccion, id) {
    if (!disponible()) return false;
    var s = await sesion();
    if (!s || !s.uid) return false;
    try {
      await pedir(base() + '/' + encodeURIComponent(coleccion) + '/' + encodeURIComponent(id), {
        method: 'DELETE',
      }, s.idToken);
      return true;
    } catch (error) {
      return false;
    }
  }

  return {
    disponible: disponible,
    listar: listar,
    leer: leer,
    uid: uid,
    guardar: guardar,
    borrar: borrar,
    aCampos: aCampos,
  };
});
