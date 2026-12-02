#!/usr/bin/env node
/* Actualiza apps/web/datos/ofertas.json con ofertas reales de Promodescuentos.
 *
 * Uso:  node scripts/actualizar-ofertas.mjs [salida]
 * Sin dependencias: descarga el RSS público, parsea los ítems y guarda un JSON
 * normalizado que la web consume directo (mismo origen, sin CORS ni backend).
 */
import { writeFile, mkdir } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';

const FEED = process.env.OFERTAS_FEED_URL || 'https://www.promodescuentos.com/rss/todas';
const SALIDA = resolve(process.argv[2] || 'apps/web/datos/ofertas.json');
const LIMITE = Number(process.env.OFERTAS_LIMITE || 36);
const UA =
  'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122 Safari/537.36';

/** Convierte "$1,319" o "$1.319,50" en centavos (MXN). */
export function precioACentavos(texto) {
  if (!texto) return null;
  const limpio = String(texto).replace(/[^\d.,]/g, '');
  if (!limpio) return null;
  let normal = limpio;
  if (/^\d{1,3}([.,]\d{3})+$/.test(limpio)) {
    // 1,319 / 1.319 / 1.319.000 -> separadores de miles, sin decimales
    normal = limpio.replace(/[.,]/g, '');
  } else if (limpio.includes(',') && limpio.includes('.')) {
    normal = limpio.lastIndexOf(',') > limpio.lastIndexOf('.')
      ? limpio.replace(/\./g, '').replace(',', '.')
      : limpio.replace(/,/g, '');
  } else if (limpio.includes(',')) {
    normal = limpio.replace(',', '.');
  }
  const numero = Number.parseFloat(normal);
  if (!Number.isFinite(numero) || numero <= 0) return null;
  return Math.round(numero * 100);
}

/** Busca un "antes $999" o "de $1,299" en el texto y lo devuelve en centavos. */
export function precioAnterior(texto, precioActual) {
  const t = String(texto || '');
  const patrones = [
    /antes\s*(?:de\s*)?\$?\s*([\d.,]{2,})/i,
    /precio\s*(?:original|normal|anterior)\s*:?\s*\$?\s*([\d.,]{2,})/i,
    /de\s+\$\s*([\d.,]{2,})/i,
  ];
  for (const patron of patrones) {
    const m = t.match(patron);
    if (!m) continue;
    const valor = precioACentavos(m[1]);
    if (valor && valor > (precioActual || 0)) return valor;
  }
  const pct = t.match(/(?:-|\b)(\d{1,2})\s*%/);
  if (pct && precioActual) {
    const p = Number(pct[1]);
    if (p > 0 && p < 95) return Math.round(precioActual / (1 - p / 100));
  }
  return null;
}

function textoDeCdata(bruto) {
  return String(bruto || '')
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/g, ' ')
    .replace(/&amp;/g, '&')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/\s+/g, ' ')
    .trim();
}

function etiqueta(item, nombre) {
  const re = new RegExp(`<${nombre}[^>]*>([\\s\\S]*?)</${nombre}>`);
  const m = item.match(re);
  return m ? m[1] : '';
}

/** Normaliza un ítem del RSS al formato que usa la web. */
export function mapearItem(item, indice) {
  const titulo = textoDeCdata(etiqueta(item, 'title'));
  if (!titulo) return null;

  const enlace = textoDeCdata(etiqueta(item, 'link'));
  const categoria = textoDeCdata(etiqueta(item, 'category'));
  const fecha = textoDeCdata(etiqueta(item, 'pubDate'));

  const merchant = item.match(/<pepper:merchant([^>]*)\/>/);
  const atributos = merchant ? merchant[1] : '';
  const tienda = (atributos.match(/name="([^"]*)"/) || [])[1] || 'Tienda';
  const precioTexto = (atributos.match(/price="([^"]*)"/) || [])[1] || '';
  const precioCentavos = precioACentavos(precioTexto);

  const imagen = (item.match(/<media:content[^>]*url="([^"]+)"/) || [])[1] || '';
  const descripcion = textoDeCdata(etiqueta(item, 'description')).slice(0, 260);
  const antes = precioAnterior(titulo + ' ' + descripcion, precioCentavos);
  const descuentoPct = antes && antes > precioCentavos
    ? Math.round(((antes - precioCentavos) / antes) * 100)
    : null;

  return {
    id: 'r' + (indice + 1) + '-' + (enlace.split('-').pop() || indice),
    titulo,
    tienda,
    precioCentavos,
    precioAntesCentavos: antes || null,
    descuentoPct: descuentoPct && descuentoPct > 0 && descuentoPct < 100 ? descuentoPct : null,
    descripcion,
    moneda: 'MXN',
    imagen,
    enlace,
    categoria,
    fecha: fecha ? new Date(fecha).toISOString() : null,
  };
}

export function parsearFeed(xml, limite = LIMITE) {
  const items = [...String(xml).matchAll(/<item>([\s\S]*?)<\/item>/g)].map((m) => m[1]);
  return items
    .map((item, i) => mapearItem(item, i))
    .filter((oferta) => oferta && oferta.enlace && oferta.precioCentavos && oferta.tienda !== 'Tienda')
    .slice(0, limite);
}

async function main() {
  const respuesta = await fetch(FEED, {
    headers: { 'user-agent': UA, accept: 'application/rss+xml, application/xml;q=0.9, */*;q=0.8' },
  });
  if (!respuesta.ok) throw new Error(`El feed respondió ${respuesta.status}`);
  const xml = await respuesta.text();
  const ofertas = parsearFeed(xml);
  if (!ofertas.length) throw new Error('El feed no trajo ofertas utilizables');

  const salida = {
    actualizadoEn: new Date().toISOString(),
    fuente: 'Promodescuentos',
    fuenteUrl: 'https://www.promodescuentos.com/',
    total: ofertas.length,
    ofertas,
  };

  await mkdir(dirname(SALIDA), { recursive: true });
  await writeFile(SALIDA, JSON.stringify(salida, null, 2) + '\n', 'utf8');
  console.log(`OK ${ofertas.length} ofertas -> ${SALIDA}`);
}

if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch((error) => {
    console.error('ERROR', error.message);
    process.exit(1);
  });
}
