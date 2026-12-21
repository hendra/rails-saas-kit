#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

export DATABASE_HOST="${DATABASE_HOST:-127.0.0.1}"
export DATABASE_PORT="${DATABASE_PORT:-55432}"
export DATABASE_USERNAME="${DATABASE_USERNAME:-rails_saas_kit}"
export DATABASE_PASSWORD="${DATABASE_PASSWORD:-rails_saas_kit}"
export RAILS_ENV="${RAILS_ENV:-test}"
export DISABLE_SPRING=1

LOG_DIR="tmp/verify"
mkdir -p "$LOG_DIR"
SUMMARY="$LOG_DIR/verify-summary.txt"
: > "$SUMMARY"

run_step() {
  local name="$1"
  shift
  local log="$LOG_DIR/${name}.log"
  echo "==> $name" | tee -a "$SUMMARY"
  if timeout "${STEP_TIMEOUT:-1200}" "$@" 2>&1 | tee "$log"; then
    echo "PASS $name" | tee -a "$SUMMARY"
  else
    local code=${PIPESTATUS[0]}
    echo "FAIL $name (exit=$code)" | tee -a "$SUMMARY"
    return "$code"
  fi
}

echo "Verify started at $(date -u +%Y-%m-%dT%H:%M:%SZ)" | tee -a "$SUMMARY"

run_step db-up make db-up
run_step db-prepare make db-prepare
run_step lint make lint
run_step typecheck make typecheck
run_step test make test
run_step test-integration make test-integration
run_step test-isolation make test-isolation
run_step tenantguard-audit make tenantguard-audit
run_step test-e2e make test-e2e
run_step build make build
run_step docker-build make docker-build
run_step security make security
run_step benchmark make benchmark
run_step docs-build make docs-build
run_step release-dry-run make release-dry-run

echo "Verify completed at $(date -u +%Y-%m-%dT%H:%M:%SZ)" | tee -a "$SUMMARY"
echo "All verification steps passed." | tee -a "$SUMMARY"
