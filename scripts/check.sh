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
  # #52: las pruebas no dependen del ambiente. Se repiten con variables que
  # cambiarían el resultado si alguna usara los valores por defecto.
  PRECIOS_PROVEEDOR=promodescuentos PRECIOS_API_URL=https://proveedor.invalid \
  PRECIOS_API_KEY=clave-falsa OFERTAS_JSON=/no/existe.json \
  ALERTAS_DB=firestore ALERTAS_JSON=/no/existe/alertas.json \
  AVISOS_ALERTAS=1 AVISOS_INTERVALO_MIN=7 \
  RATE_LIMIT_GLOBAL=1 RATE_LIMIT_PRODUCTOS=1 RATE_LIMIT_ALERTAS=1 RATE_LIMIT_AUTH=1 \
  NODE_ENV=production CORS_ORIGINS=https://otro.invalid TRUST_PROXY=1 \
  FIREBASE_SERVICE_ACCOUNT_JSON='{}' FIREBASE_WEB_API_KEY=clave-falsa \
    node --test --test-reporter=dot test/*.test.js
)

node --test scripts/actualizar-ofertas.test.mjs

for archivo in apps/web/sw.js apps/web/js/*.js apps/web/js/*.mjs apps/web/js/app/*.js apps/web/js/dominio/*.js; do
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
