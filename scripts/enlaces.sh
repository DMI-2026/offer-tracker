#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

html="apps/web/index.html"
if [ ! -f "$html" ]; then
  echo "Falta $html" >&2
  exit 1
fi

faltan=0
while IFS= read -r referencia; do
  case "$referencia" in
    ""|"#"*|http://*|https://*|//*|data:*|mailto:*|tel:*|javascript:*) continue ;;
  esac
  archivo="apps/web/${referencia%%\?*}"
  if [ ! -f "$archivo" ]; then
    echo "Falta $archivo (referenciado en $html)" >&2
    faltan=1
  fi
done < <(
  grep -oE '(href|src)="[^"]+"' "$html" \
    | sed -E 's/^(href|src)="//; s/"$//'
)

if [ "$faltan" -ne 0 ]; then
  echo "Hay enlaces internos rotos" >&2
  exit 1
fi

echo "OK"
