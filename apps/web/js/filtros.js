(function (raiz, fabrica) {
  if (typeof module === 'object' && module.exports) {
    module.exports = fabrica(require('./util.js'), require('./estado.js'));
  } else {
    raiz.CazaFiltros = fabrica(raiz.CazaUtil, raiz.CazaEstado);
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function (Util, Estado) {

  const RANGOS = {
    todos: [0, Infinity],
    bajo: [0, 100000],
    medio: [100000, 500000],
    alto: [500000, Infinity],
  };

  /** Filtra el catálogo por consulta y categoría. */
  function filtrar(productos, opciones) {
    const op = opciones || {};
    const q = Util.normalizar(op.consulta || '');
    return productos.filter((p) => {
      const texto =
        Util.normalizar(p.nombre) + ' ' +
        Util.normalizar(p.marca) + ' ' +
        Util.normalizar(p.categoria) + ' ' +
        Util.normalizar(p.desc || '');
      if (q && !texto.includes(q)) return false;
      if (op.categoria && op.categoria !== 'Todas' && p.categoria !== op.categoria) return false;
      const [desde, hasta] = RANGOS[op.precio] || RANGOS.todos;
      const precio = Estado.precioMin(p);
      if (precio < desde || precio > hasta) return false;
      if (op.tiendas && op.tiendas.length && !p.ofertas.some((o) => op.tiendas.includes(o.t))) {
        return false;
      }
      return true;
    });
  }

  /** Aplica el orden pedido sobre una lista ya filtrada. */
  function ordenar(lista, orden) {
    const copia = [...lista];
    if (orden === 'precio') copia.sort((a, b) => Estado.precioMin(a) - Estado.precioMin(b));
    if (orden === 'ahorro') copia.sort((a, b) => Estado.ahorroPct(b) - Estado.ahorroPct(a));
    return copia;
  }

  function buscar(productos, opciones) {
    return ordenar(filtrar(productos, opciones), (opciones || {}).orden);
  }

  return { RANGOS, filtrar, ordenar, buscar };
});
