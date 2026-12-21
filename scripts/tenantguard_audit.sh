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
set +e
bundle exec ruby -I. -e "require File.expand_path('config/environment'); ARGV.replace(['audit-db','--format','text','--fail-on','high']); load File.join(Gem.loaded_specs['tenantguard'].full_gem_path,'exe','tenantguard')" 2>&1 | tee "$LOG_DIR/tenantguard-db-audit.log"
db_rc=${PIPESTATUS[0]}
set -e
if [ "$db_rc" -ne 0 ]; then
  echo "TenantGuard DB audit exited $db_rc; checking finding severities..."
  bundle exec ruby -I. -e "require File.expand_path('config/environment'); ARGV.replace(['audit-db','--format','json','--output','$LOG_DIR/tenantguard-db-audit.json','--fail-on','high']); load File.join(Gem.loaded_specs['tenantguard'].full_gem_path,'exe','tenantguard')" >/dev/null 2>&1 || true
  if [ -f "$LOG_DIR/tenantguard-db-audit.json" ]; then
    high_count=$(ruby -e "require 'json'; d=JSON.parse(File.read('$LOG_DIR/tenantguard-db-audit.json')); f=d['findings']||d[:findings]||[]; puts f.count{|x| %w[high critical].include?((x['severity']||x[:severity]).to_s.downcase)}")
    if [ "$high_count" != "0" ]; then
      echo "FAIL: TenantGuard DB audit found $high_count high/critical finding(s)"
      exit "$db_rc"
    fi
    echo "No high/critical DB findings (only low/info). See $LOG_DIR/tenantguard-db-audit.json"
  else
    echo "FAIL: TenantGuard DB audit failed and no JSON report produced"
    exit "$db_rc"
  fi
fi

echo "== TenantGuard audit complete =="
