// Derivados de un producto: nunca mutan el original.

function ordenadas(producto) {
  return [...producto.ofertas].sort((a, b) => a.precio - b.precio);
}

function mejor(producto) {
  return ordenadas(producto)[0];
}

function precioMin(producto) {
  return mejor(producto).precio;
}

function precioMax(producto) {
  const o = ordenadas(producto);
  return o[o.length - 1].precio;
}

function ahorroPct(producto) {
  const max = precioMax(producto);
  if (!max) return 0;
  return Math.round(((max - precioMin(producto)) / max) * 100);
}

function porId(productos, id) {
  return productos.find((p) => p.id === id) || null;
}

/**
 * Historial de 30 días determinista: la misma entrada da la misma curva.
 * Último punto = precio mínimo actual (para que la gráfica cierre en el precio de hoy).
 */
function historial(producto, dias = 30) {
  let semilla = 0;
  for (let i = 0; i < producto.id.length; i++) {
    semilla += producto.id.charCodeAt(i) * (i + 3);
  }
  const base = precioMin(producto);
  const puntos = [];
  let x = semilla % 977;
  for (let i = 0; i < dias; i++) {
    x = (x * 1103515245 + 12345) % 2147483648;
    puntos.push(Math.round(base * (1 + (x / 2147483648 - 0.46) * 0.16)));
  }
  puntos[dias - 1] = base;
  return puntos;
}

var CazaEstado = { ordenadas, mejor, precioMin, precioMax, ahorroPct, porId, historial };
if (typeof module === 'object' && module.exports) module.exports = CazaEstado;
else globalThis.CazaEstado = CazaEstado;
