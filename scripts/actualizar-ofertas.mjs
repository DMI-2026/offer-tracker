#!/usr/bin/env node
/* Actualiza apps/web/datos/ofertas.json con ofertas reales de Promodescuentos.
 *
 * Uso:  node scripts/actualizar-ofertas.mjs [salida]
 * Sin dependencias: descarga el RSS público, parsea los ítems y guarda un JSON
 * normalizado que la web consume directo (mismo origen, sin CORS ni backend).
 */
import { writeFile, readFile, mkdir } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const FEED = process.env.OFERTAS_FEED_URL || 'https://www.promodescuentos.com/rss/todas';
const SALIDA = resolve(process.argv[2] || 'apps/web/datos/ofertas.json');
const HISTORIAL = resolve(process.argv[3] || 'apps/web/datos/historial.json');
const LIMITE = Number(process.env.OFERTAS_LIMITE || 36);
const UA = 'Cazaofertas/1.0 (+https://github.com/DMI-2026/offer-tracker)';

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
  const enlaceSeguro = /^https:\/\//i.test(enlace);
  const imagenSegura = !imagen || /^https:\/\//i.test(imagen);
  if (!enlaceSeguro || !imagenSegura) return null;

  const clave = (enlace.match(/-(\d+)\/?$/) || [])[1] || '';
  const fechaValida = fecha && !Number.isNaN(Date.parse(fecha)) ? new Date(fecha).toISOString() : null;

  return {
    // Estable entre actualizaciones: no lleva la posición en el feed (#109).
    // `clave` (la misma de historial.json) no cambia.
    id: 'po-' + (clave || enlace.split('-').pop() || indice),
    clave,
    titulo,
    tienda,
    precioCentavos,
    moneda: 'MXN',
    imagen,
    enlace,
    categoria,
    fecha: fechaValida,
  };
}

export function parsearFeed(xml, limite = LIMITE) {
  const items = [...String(xml).matchAll(/<item>([\s\S]*?)<\/item>/g)].map((m) => m[1]);
  return items
    .map((item, i) => mapearItem(item, i))
    .filter((oferta) => oferta && oferta.enlace && oferta.precioCentavos && oferta.tienda !== 'Tienda')
    .slice(0, limite);
}

/**
 * Guarda un punto por día y por oferta en datos/historial.json.
 * Es el historial real que usa la web; nunca se inventan precios.
 */
export async function actualizarHistorial(ofertas, ruta = HISTORIAL) {
  let previo = {};
  try {
    previo = JSON.parse(await readFile(ruta, 'utf8'));
  } catch (error) {}
  const guardadas = previo && previo.series && typeof previo.series === 'object' ? previo.series : {};
  // Se compara contra el texto de antes: si se editara la misma serie en su
  // lugar, anterior y actual saldrían iguales y nunca se escribiría.
  const anterior = JSON.stringify(guardadas);
  const series = JSON.parse(anterior);
  const hoy = new Date().toISOString().slice(0, 10);

  for (const oferta of ofertas) {
    if (!oferta || !oferta.clave || !oferta.precioCentavos) continue;
    const puntos = Array.isArray(series[oferta.clave]) ? series[oferta.clave] : [];
    const ultimo = puntos[puntos.length - 1];
    if (ultimo && ultimo.d === hoy) ultimo.p = oferta.precioCentavos;
    else puntos.push({ d: hoy, p: oferta.precioCentavos });
    series[oferta.clave] = puntos.slice(-60);
  }

  const actual = JSON.stringify(series);
  if (anterior === actual && previo && previo.actualizadoEn) return series;
  const paquete = { actualizadoEn: new Date().toISOString(), series };
  await mkdir(dirname(ruta), { recursive: true });
  await writeFile(ruta, JSON.stringify(paquete, null, 2) + '\n', 'utf8');
  return series;
}

/**
 * Escribe datos/ofertas.json solo si las ofertas cambiaron. Si son las mismas,
 * deja el archivo (y su actualizadoEn) intacto para que el cron no haga un
 * commit en cada corrida (#45). Devuelve true si escribió.
 */
export async function guardarOfertas(ofertas, ruta = SALIDA) {
  let anterior = null;
  try {
    anterior = JSON.parse(await readFile(ruta, 'utf8'));
  } catch (error) {}
  if (anterior && JSON.stringify(anterior.ofertas) === JSON.stringify(ofertas)) {
    return false;
  }
  const salida = {
    actualizadoEn: new Date().toISOString(),
    fuente: 'Promodescuentos',
    fuenteUrl: 'https://www.promodescuentos.com/',
    total: ofertas.length,
    ofertas,
  };
  await mkdir(dirname(ruta), { recursive: true });
  await writeFile(ruta, JSON.stringify(salida, null, 2) + '\n', 'utf8');
  return true;
}

async function main() {
  const respuesta = await fetch(FEED, {
    headers: { 'user-agent': UA, accept: 'application/rss+xml, application/xml;q=0.9, */*;q=0.8' },
    signal: AbortSignal.timeout(15000),
  });
  if (!respuesta.ok) throw new Error(`El feed respondió ${respuesta.status}`);
  const xml = await respuesta.text();
  const ofertas = parsearFeed(xml);
  if (!ofertas.length) throw new Error('El feed no trajo ofertas utilizables');

  const escrito = await guardarOfertas(ofertas);
  const series = await actualizarHistorial(ofertas);
  console.log(
    `OK ${ofertas.length} ofertas -> ${SALIDA}${escrito ? '' : ' (sin cambios)'} ` +
      `(historial: ${Object.keys(series).length} productos)`
  );
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((error) => {
    console.error('ERROR', error.message);
    process.exit(1);
  });
}
