#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if command -v flutter >/dev/null 2>&1; then
  (cd apps/mobile && flutter pub get && flutter analyze && flutter test)
else
  echo "flutter no instalado: se omite apps/mobile"
fi
if [ -f apps/api/package.json ]; then (cd apps/api && node --test); fi

for archivo in apps/web/js/*.js; do
  [ -e "$archivo" ] || continue
  node --check "$archivo"
done

for requerido in apps/web/index.html apps/web/css/estilos.css; do
  if [ ! -f "$requerido" ]; then
    echo "Falta $requerido" >&2
    exit 1
  fi
done

echo "OK"
