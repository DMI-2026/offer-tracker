#!/bin/sh
# Descarga ofertas.json e historial.json publicados en GitHub Pages y los
# reemplaza de forma atómica en la carpeta que la API monta como /datos
# (OFERTAS_JSON y HISTORIAL_JSON). Lo corre el timer
# cazaofertas-ofertas.timer cada 30 minutos. Si la descarga o el formato de
# un archivo fallan, ese archivo y los que siguen quedan como estaban y el
# script termina con error (systemd lo registra).
set -eu

DESTINO="${1:-$(dirname "$0")/datos}"
BASE="https://dmi-2026.github.io/offer-tracker/datos"

mkdir -p "$DESTINO"
tmp=""
trap 'if [ -n "$tmp" ]; then rm -f "$tmp"; fi' EXIT

# descargar <archivo>: baja $BASE/<archivo> a un temporal de la misma carpeta,
# revisa su forma mínima y lo mueve encima del anterior (mv es atómico).
descargar() {
  archivo="$1"
  tmp="$(mktemp "$DESTINO/.$archivo.XXXXXX")"
  curl -fsS --max-time 30 --max-filesize 5000000 -o "$tmp" "$BASE/$archivo"
  # Revisión mínima de forma; la API valida cada oferta y cada punto.
  python3 - "$tmp" "$archivo" <<'PY'
import json, sys
ruta, archivo = sys.argv[1], sys.argv[2]
datos = json.load(open(ruta, encoding="utf-8"))
if not isinstance(datos, dict):
    sys.exit(archivo + " no es un objeto JSON")
if archivo == "ofertas.json" and not isinstance(datos.get("ofertas"), list):
    sys.exit("ofertas.json sin la lista 'ofertas'")
if archivo == "historial.json" and not isinstance(datos.get("series"), dict):
    sys.exit("historial.json sin el objeto 'series'")
PY
  chmod 644 "$tmp"
  mv "$tmp" "$DESTINO/$archivo"
  tmp=""
}

descargar ofertas.json
descargar historial.json
