#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

export DATABASE_HOST="${DATABASE_HOST:-127.0.0.1}"
export DATABASE_PORT="${DATABASE_PORT:-55432}"
export DATABASE_USERNAME="${DATABASE_USERNAME:-rails_saas_kit}"
export DATABASE_PASSWORD="${DATABASE_PASSWORD:-rails_saas_kit}"
export RAILS_ENV="${RAILS_ENV:-development}"

mkdir -p tmp/verify
bin/rails runner scripts/benchmark.rb
