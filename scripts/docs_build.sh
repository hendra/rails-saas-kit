#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -d docs-site ]; then
  echo "docs-site missing" >&2
  exit 1
fi

cd docs-site
if [ ! -d node_modules ]; then
  npm install --no-audit --no-fund
fi
npm run build
