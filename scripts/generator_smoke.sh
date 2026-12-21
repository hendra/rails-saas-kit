#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="${TMPDIR:-/tmp/opencode}/rails-saas-kit-gen-smoke"
DB_BASE="${GEN_SMOKE_DB_BASE:-rails_saas_kit_gen_smoke_test}"
export DATABASE_HOST="${DATABASE_HOST:-127.0.0.1}"
export DATABASE_PORT="${DATABASE_PORT:-55432}"
export DATABASE_USERNAME="${DATABASE_USERNAME:-rails_saas_kit}"
export DATABASE_PASSWORD="${DATABASE_PASSWORD:-rails_saas_kit}"
export DISABLE_SPRING=1
export RAILS_ENV=test
# Isolate all test DBs from the main workspace DBs.
export DATABASE_TEST_NAME="${DB_BASE}"
export DATABASE_TEST_CACHE_NAME="${DB_BASE}_cache"
export DATABASE_TEST_QUEUE_NAME="${DB_BASE}_queue"
export DATABASE_TEST_CABLE_NAME="${DB_BASE}_cable"

rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR"
trap 'rm -rf "$TMP_DIR"' EXIT

# Clean copy of the app (no git metadata or runtime artifacts).
tar -C "$ROOT_DIR" \
  --exclude=.git --exclude=tmp --exclude=log --exclude=storage --exclude=vendor \
  --exclude=node_modules --exclude=docs-site/node_modules \
  -cf - . | tar -C "$TMP_DIR" -xf -

cd "$TMP_DIR"
export BUNDLE_GEMFILE="$TMP_DIR/Gemfile"

bundle check >/dev/null || bundle install

bin/rails db:drop db:create db:schema:load >/dev/null
bin/rails generate tenant_resource Widget name:string description:text --force >/dev/null
bin/rails db:migrate >/dev/null
bundle exec rspec spec/models/widget_spec.rb spec/requests/widgets_tenant_isolation_spec.rb --format documentation

bin/rails db:drop >/dev/null || true
echo "GENERATOR_SMOKE_PASS"
