// Catálogo de ejemplo: mismo contrato que consumirá la API. Desde #109 la web
// ya no lo muestra (solo ofertas reales); se usa en pruebas y en TIENDAS.
// oferta = { t: clave de tienda, precio: centavos enteros, envio: centavos, hace: minutos }

// URL de Unsplash; cada foto se verificó con HTTP 200 antes de darla de alta.
const IMG = (id) => `https://images.unsplash.com/photo-${id}?auto=format&fit=crop&w=700&q=80`;

const TIENDAS = {
  amazon: { nombre: 'Amazon', icono: 'package' },
  liverpool: { nombre: 'Liverpool', icono: 'bag' },
  mercado: { nombre: 'Mercado Libre', icono: 'tag' },
  walmart: { nombre: 'Walmart', icono: 'cart' },
  coppel: { nombre: 'Coppel', icono: 'store' },
  sears: { nombre: 'Sears', icono: 'store' },
};

const CATEGORIAS = ['Todas', 'Tecnología', 'Audio', 'Hogar', 'Deporte', 'Moda', 'Gaming'];

const PRODUCTOS = [
  { id: 'p01', nombre: 'Audífonos Soundcore Life Q30', marca: 'Anker', categoria: 'Audio',
    img: IMG('1505740420928-5e560c06d30e'),
    desc: 'Cancelación activa de ruido, 40 h de batería.',
    ofertas: [
      { t: 'amazon', precio: 129900, envio: 0, hace: 25 },
      { t: 'liverpool', precio: 159900, envio: 9900, hace: 90 },
      { t: 'mercado', precio: 118900, envio: 0, hace: 12 },
    ] },
  { id: 'p02', nombre: 'Laptop Lenovo IdeaPad 3 15"', marca: 'Lenovo', categoria: 'Tecnología',
    img: IMG('1496181133206-80ce9b88a853'),
    desc: 'Ryzen 5, 16 GB de RAM, SSD de 512 GB.',
    ofertas: [
      { t: 'amazon', precio: 1149900, envio: 0, hace: 40 },
      { t: 'liverpool', precio: 1249900, envio: 9900, hace: 120 },
      { t: 'walmart', precio: 1099900, envio: 4900, hace: 65 },
    ] },
  { id: 'p03', nombre: 'Tenis Nike Revolution 7', marca: 'Nike', categoria: 'Deporte',
    img: IMG('1542291026-7eec264c27ff'),
    desc: 'Malla transpirable y amortiguación suave.',
    ofertas: [
      { t: 'liverpool', precio: 129900, envio: 9900, hace: 55 },
      { t: 'mercado', precio: 99900, envio: 0, hace: 18 },
      { t: 'sears', precio: 119900, envio: 0, hace: 240 },
    ] },
  { id: 'p04', nombre: 'Cafetera Oster 12 tazas', marca: 'Oster', categoria: 'Hogar',
    img: IMG('1517668808822-9ebb02f2a0e6'),
    desc: 'Programable, jarra de vidrio y filtro permanente.',
    ofertas: [
      { t: 'walmart', precio: 89900, envio: 4900, hace: 32 },
      { t: 'coppel', precio: 95900, envio: 5000, hace: 150 },
      { t: 'amazon', precio: 84900, envio: 0, hace: 8 },
    ] },
  { id: 'p05', nombre: 'Samsung Galaxy A55 5G', marca: 'Samsung', categoria: 'Tecnología',
    img: IMG('1511707171634-5f897ff02aa9'),
    desc: '128 GB, cámara de 50 MP con estabilización.',
    ofertas: [
      { t: 'amazon', precio: 649900, envio: 0, hace: 22 },
      { t: 'liverpool', precio: 699900, envio: 9900, hace: 75 },
      { t: 'mercado', precio: 619900, envio: 0, hace: 5 },
    ] },
  { id: 'p06', nombre: 'Monitor LG 24" IPS', marca: 'LG', categoria: 'Tecnología',
    img: IMG('1527443224154-c4a3942d3acf'),
    desc: 'Panel IPS 75 Hz con FreeSync.',
    ofertas: [
      { t: 'amazon', precio: 249900, envio: 0, hace: 48 },
      { t: 'walmart', precio: 229900, envio: 4900, hace: 130 },
      { t: 'sears', precio: 259900, envio: 0, hace: 310 },
    ] },
  { id: 'p07', nombre: 'Teclado mecánico Logitech G413', marca: 'Logitech', categoria: 'Gaming',
    img: IMG('1587829741301-dc798b83add3'),
    desc: 'Switches mecánicos, cuerpo de aluminio e iluminación blanca para sesiones largas.',
    ofertas: [
      { t: 'amazon', precio: 109900, envio: 0, hace: 15 },
      { t: 'mercado', precio: 98900, envio: 0, hace: 42 },
      { t: 'liverpool', precio: 119900, envio: 9900, hace: 95 },
    ] },
  { id: 'p08', nombre: 'Silla gamer Xzeal Pro', marca: 'Xzeal', categoria: 'Gaming',
    img: IMG('1598300042247-d088f8ab3a91'),
    desc: 'Reclinable, soporte lumbar, reposabrazos ajustables y base de acero.',
    ofertas: [
      { t: 'coppel', precio: 289900, envio: 5000, hace: 100 },
      { t: 'mercado', precio: 259900, envio: 0, hace: 44 },
      { t: 'amazon', precio: 274900, envio: 0, hace: 19 },
    ] },
];

var CazaDatos = { PRODUCTOS: PRODUCTOS, TIENDAS: TIENDAS, CATEGORIAS: CATEGORIAS };
if (typeof module === 'object' && module.exports) module.exports = CazaDatos;
else globalThis.CazaDatos = CazaDatos;
