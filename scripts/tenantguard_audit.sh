#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

export DATABASE_HOST="${DATABASE_HOST:-127.0.0.1}"
export DATABASE_PORT="${DATABASE_PORT:-55432}"
export DATABASE_USERNAME="${DATABASE_USERNAME:-rails_saas_kit}"
export DATABASE_PASSWORD="${DATABASE_PASSWORD:-rails_saas_kit}"
export RAILS_ENV="${RAILS_ENV:-test}"

LOG_DIR="tmp/verify"
mkdir -p "$LOG_DIR"

echo "== TenantGuard version =="
bundle exec tenantguard version | tee "$LOG_DIR/tenantguard-version.log"

echo "== TenantGuard static audit (fail-on high) =="
bundle exec tenantguard audit --path app --format text --fail-on high | tee "$LOG_DIR/tenantguard-audit.log"

echo "== TenantGuard JSON report =="
bundle exec tenantguard audit --path app --format json --output "$LOG_DIR/tenantguard-audit.json" --fail-on high

echo "== TenantGuard DB audit (Rails context, fail-on high) =="
bundle exec ruby -I. -e "require File.expand_path('config/environment'); ARGV.replace(['audit-db','--format','text','--fail-on','high']); load File.join(Gem.loaded_specs['tenantguard'].full_gem_path,'exe','tenantguard')" 2>&1 | tee "$LOG_DIR/tenantguard-db-audit.log"

echo "== TenantGuard audit complete =="
