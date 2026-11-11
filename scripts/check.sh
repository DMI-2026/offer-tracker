#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
if command -v flutter >/dev/null 2>&1; then
  (cd apps/mobile && flutter pub get && flutter analyze && flutter test)
else
  echo "flutter no instalado: se omite apps/mobile"
fi
if [ -f apps/api/package.json ]; then (cd apps/api && node --test); fi
echo "OK"
