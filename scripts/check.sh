#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

for herramienta in flutter node npm; do
  if ! command -v "$herramienta" >/dev/null 2>&1; then
    echo "Falta $herramienta; instala los requisitos del README." >&2
    exit 1
  fi
done

(
  cd apps/mobile
  flutter pub get
  dart format --output=none --set-exit-if-changed lib test
  flutter analyze
  flutter test
)

(
  cd apps/api
  npm ci
  node --test test/*.test.js
)

node --test scripts/actualizar-ofertas.test.mjs

for archivo in apps/web/js/*.js apps/web/js/*.mjs apps/web/js/app/*.js apps/web/js/dominio/*.js; do
  [ -e "$archivo" ] || continue
  node --check "$archivo"
done

for requerido in apps/web/index.html apps/web/css/base.css apps/web/css/componentes.css apps/web/css/responsive.css apps/web/css/ajustes.css apps/web/sw.js; do
  if [ ! -f "$requerido" ]; then
    echo "Falta $requerido" >&2
    exit 1
  fi
done

(cd apps/web && node --test)

echo "OK"
