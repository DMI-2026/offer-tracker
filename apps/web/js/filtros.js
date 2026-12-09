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

  const CATEGORIA_POR_DEFECTO = 'Otros';

  /** Categoría de un producto; sin categoría (o no texto) es «Otros». */
  function categoriaDe(producto) {
    const texto = producto && typeof producto.categoria === 'string' ? producto.categoria.trim() : '';
    return texto || CATEGORIA_POR_DEFECTO;
  }

  /**
   * Categorías del catálogo con su cantidad de ofertas, de mayor a menor
   * (a igual cantidad, por nombre sin acentos). Para los chips de la portada.
   */
  function categorias(productos) {
    const cuentas = new Map();
    (Array.isArray(productos) ? productos : []).forEach((p) => {
      const nombre = categoriaDe(p);
      cuentas.set(nombre, (cuentas.get(nombre) || 0) + 1);
    });
    return [...cuentas]
      .map(([nombre, cantidad]) => ({ nombre, cantidad }))
      .sort((a, b) =>
        b.cantidad - a.cantidad ||
        Util.normalizar(a.nombre).localeCompare(Util.normalizar(b.nombre), 'es'));
  }

  /** Filtra el catálogo por consulta, categoría, precio y tienda. */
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
      if (op.categoria && op.categoria !== 'Todas' && categoriaDe(p) !== op.categoria) return false;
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

  return { RANGOS, categoriaDe, categorias, filtrar, ordenar, buscar };
});
