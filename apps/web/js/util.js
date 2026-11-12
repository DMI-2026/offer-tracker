// Utilidades de formato sin dependencias.

/** 129900 -> "$1,299" */
function pesos(centavos) {
  const enteros = Math.floor(centavos / 100);
  return '$' + enteros.toLocaleString('es-MX');
}

/** 25 -> "hace 25 min" */
function hace(minutos) {
  if (minutos < 60) return 'hace ' + minutos + ' min';
  if (minutos < 1440) return 'hace ' + Math.floor(minutos / 60) + ' h';
  return 'hace ' + Math.floor(minutos / 1440) + ' días';
}

/** 2500 -> "+$25" */
function diferencia(centavos) {
  return (centavos >= 0 ? '+' : '−') + pesos(Math.abs(centavos));
}

module.exports = { pesos, hace, diferencia };
