#!/usr/bin/env bash
set -euo pipefail

# Le serveur local est uniquement accessible par USB via adb reverse.
fixit_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fixit_port="${FIXIT_LOCAL_PORT:-3017}"

if ! command -v adb >/dev/null 2>&1; then
  echo 'adb est introuvable. Ajoutez Android SDK platform-tools au PATH.' >&2
  exit 1
fi
if ! command -v flutter >/dev/null 2>&1; then
  echo 'flutter est introuvable. Ajoutez le SDK Flutter au PATH.' >&2
  exit 1
fi
if ! curl --fail --silent "http://127.0.0.1:${fixit_port}/health" >/dev/null; then
  echo "L’API FixIt ne répond pas sur le port ${fixit_port}." >&2
  exit 1
fi

adb wait-for-device
adb reverse "tcp:${fixit_port}" "tcp:${fixit_port}"
cd "${fixit_root}/app"
fixit_defines=(--dart-define=USE_MOCK=false --dart-define="API_BASE_URL=http://127.0.0.1:${fixit_port}/api/v1")
for fixit_option in GOOGLE_SERVER_CLIENT_ID GOOGLE_IOS_CLIENT_ID APPLE_SERVICE_ID APPLE_REDIRECT_URL; do
  if [ -n "${!fixit_option:-}" ]; then
    fixit_defines+=("--dart-define=${fixit_option}=${!fixit_option}")
  fi
done
exec flutter run "${fixit_defines[@]}"
