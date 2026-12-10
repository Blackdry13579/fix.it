#!/usr/bin/env bash
set -euo pipefail

fixit_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fixit_port="${FIXIT_LOCAL_PORT:-3017}"

if ! docker inspect fixit-local-mongo >/dev/null 2>&1; then
  echo 'La base locale fixit-local-mongo est absente. Consultez docs/mobile.md.' >&2
  exit 1
fi
if [ "$(docker inspect -f '{{.State.Running}}' fixit-local-mongo)" != true ]; then
  docker start fixit-local-mongo >/dev/null
fi
cd "${fixit_root}/api"
export MONGODB_URI=mongodb://127.0.0.1:27028/fixit
export PORT="${fixit_port}"
exec npm run dev
