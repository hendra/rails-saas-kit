#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

LOG_DIR="tmp/verify"
mkdir -p "$LOG_DIR"

echo "== Brakeman =="
bundle exec brakeman -q --no-pager -o "$LOG_DIR/brakeman.txt" -o "$LOG_DIR/brakeman.json"
echo "Brakeman OK"

echo "== Bundler Audit =="
bundle exec bundle-audit check --update 2>&1 | tee "$LOG_DIR/bundler-audit.log"

echo "== Gitleaks (git history) =="
if command -v gitleaks >/dev/null 2>&1; then
  gitleaks detect --source . --redact --report-path "$LOG_DIR/gitleaks.json" 2>&1 | tee "$LOG_DIR/gitleaks.log"
else
  # Use pinned container image; fail if unavailable.
  docker run --rm -v "$(pwd):/repo" -w /repo zricethezav/gitleaks:v8.24.2 detect --source /repo --redact --report-path /repo/tmp/verify/gitleaks.json 2>&1 | tee "$LOG_DIR/gitleaks.log"
fi

echo "== Trivy filesystem scan =="
# Skip vendored gems / caches / generated artifacts; root Gemfile.lock and source are still scanned.
TRIVY_SKIP_DIRS="vendor,docs-site/node_modules,docs-site/dist,docs-site/.astro,tmp,log,storage"
if command -v trivy >/dev/null 2>&1; then
  trivy fs --severity HIGH,CRITICAL --exit-code 1 --no-progress --scanners vuln,secret,misconfig --skip-dirs "$TRIVY_SKIP_DIRS" . 2>&1 | tee "$LOG_DIR/trivy-fs.log"
else
  docker run --rm -v "$(pwd):/repo" -v trivy-cache:/root/.cache/trivy aquasec/trivy:0.61.1 fs --severity HIGH,CRITICAL --exit-code 1 --no-progress --scanners vuln,secret,misconfig --skip-dirs "$TRIVY_SKIP_DIRS" /repo 2>&1 | tee "$LOG_DIR/trivy-fs.log"
fi

echo "== Trivy image scan =="
IMAGE_TAG="rails-saas-kit:verify"
if docker image inspect "$IMAGE_TAG" >/dev/null 2>&1; then
  # Full report (all severities/statuses) saved for triage; gate fails on fixable HIGH/CRITICAL.
  if command -v trivy >/dev/null 2>&1; then
    trivy image --severity HIGH,CRITICAL --no-progress "$IMAGE_TAG" 2>&1 | tee "$LOG_DIR/trivy-image-full.log" || true
    trivy image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --no-progress "$IMAGE_TAG" 2>&1 | tee "$LOG_DIR/trivy-image.log"
  else
    docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache/trivy aquasec/trivy:0.61.1 image --severity HIGH,CRITICAL --no-progress "$IMAGE_TAG" 2>&1 | tee "$LOG_DIR/trivy-image-full.log" || true
    docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache/trivy aquasec/trivy:0.61.1 image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --no-progress "$IMAGE_TAG" 2>&1 | tee "$LOG_DIR/trivy-image.log"
  fi
else
  echo "Image $IMAGE_TAG not found; build it before image scan (make docker-build)." | tee "$LOG_DIR/trivy-image.log"
  exit 1
fi

echo "== JS dependency audit =="
if [ -f package.json ]; then
  npm audit --audit-level=high 2>&1 | tee "$LOG_DIR/npm-audit.log"
else
  echo "No package.json; importmap-managed JS dependencies (no npm lockfile to audit)." | tee "$LOG_DIR/npm-audit.log"
fi

echo "== Security scan complete =="
