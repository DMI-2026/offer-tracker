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
  node --test
)

echo "OK"
