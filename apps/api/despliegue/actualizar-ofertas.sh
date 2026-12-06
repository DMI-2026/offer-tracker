#!/bin/sh
# Descarga ofertas.json publicado en GitHub Pages y lo reemplaza de forma
# atómica en la carpeta que la API monta como /datos. Lo corre el timer
# cazaofertas-ofertas.timer cada 30 minutos. Si la descarga o el formato
# fallan, deja el archivo anterior.
set -eu

DESTINO="${1:-$(dirname "$0")/datos}"
URL="https://dmi-2026.github.io/offer-tracker/datos/ofertas.json"

mkdir -p "$DESTINO"
tmp="$(mktemp "$DESTINO/.ofertas.XXXXXX")"
trap 'rm -f "$tmp"' EXIT

curl -fsS --max-time 30 --max-filesize 5000000 -o "$tmp" "$URL"
# Revisión mínima de forma; la API valida cada oferta (validarItemFeed).
python3 - "$tmp" <<'PY'
import json, sys
datos = json.load(open(sys.argv[1], encoding="utf-8"))
if not isinstance(datos, dict) or not isinstance(datos.get("ofertas"), list):
    sys.exit("ofertas.json sin la lista 'ofertas'")
PY

chmod 644 "$tmp"
mv "$tmp" "$DESTINO/ofertas.json"
trap - EXIT
