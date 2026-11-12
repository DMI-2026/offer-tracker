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

module.exports = { ordenadas, mejor, precioMin, precioMax, ahorroPct, porId };
