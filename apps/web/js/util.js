// Utilidades de formato sin dependencias.

/** 129900 -> "$1,299" */
function pesos(centavos) {
  // Se redondea al centavo más cercano: 129950 -> $1,300 (no se trunca).
  const enteros = Math.round(centavos / 100);
  return '$' + enteros.toLocaleString('es-MX');
}

/** 25 -> "hace 25 min" */
function hace(minutos) {
  if (minutos < 60) return 'hace ' + minutos + ' min';
  if (minutos < 1440) return 'hace ' + Math.floor(minutos / 60) + ' h';
  var dias = Math.floor(minutos / 1440);
  return 'hace ' + dias + (dias === 1 ? ' día' : ' días');
}

/** 2500 -> "+$25" */
function diferencia(centavos) {
  return (centavos >= 0 ? '+' : '−') + pesos(Math.abs(centavos));
}

const ACENTOS = 'áàäâãéèëêíìïîóòöôõúùüûñç';
const PLANOS = 'aaaaaeeeeiiiiooooouuuunc';

/** "Audífonos" -> "audifonos" */
function normalizar(texto) {
  let r = String(texto).toLowerCase();
  for (let i = 0; i < ACENTOS.length; i++) {
    r = r.split(ACENTOS[i]).join(PLANOS[i]);
  }
  return r.trim();
}

/** (1, 'alerta') -> "1 alerta"; (2, 'alerta') -> "2 alertas". */
function plural(cantidad, singular, varios) {
  return cantidad + ' ' + (cantidad === 1 ? singular : varios || singular + 's');
}

var CazaUtil = { pesos, hace, diferencia, normalizar, plural };
if (typeof module === 'object' && module.exports) module.exports = CazaUtil;
else globalThis.CazaUtil = CazaUtil;
