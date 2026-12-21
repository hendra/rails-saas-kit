#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

LOG_DIR="tmp/verify"
mkdir -p "$LOG_DIR"
OUT_DIR="tmp/release-dry-run"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

VERSION="v0.1.0-rc.1"

echo "== Release dry run for ${VERSION} =="

test -f CHANGELOG.md
grep -q "0.1.0-rc.1" CHANGELOG.md

echo "== Building source archive =="
git archive --format=tar.gz --prefix="rails-saas-kit-${VERSION}/" HEAD > "$OUT_DIR/rails-saas-kit-${VERSION}.tar.gz"

echo "== Checksums =="
(cd "$OUT_DIR" && sha256sum rails-saas-kit-${VERSION}.tar.gz > SHA256SUMS.txt)
cat "$OUT_DIR/SHA256SUMS.txt"

echo "== SBOM (best effort) =="
if command -v syft >/dev/null 2>&1; then
  syft dir:. -o spdx-json > "$OUT_DIR/sbom.spdx.json"
else
  echo "syft not installed; SBOM generation skipped (documented limitation)." | tee "$OUT_DIR/sbom-note.txt"
fi

echo "== Container image check =="
if docker image inspect rails-saas-kit:verify >/dev/null 2>&1; then
  docker image inspect rails-saas-kit:verify --format '{{.Id}} {{.RepoTags}}' | tee "$OUT_DIR/image.txt"
else
  echo "Container image rails-saas-kit:verify not found locally (CI build-scan-publish job builds/scans separately)." | tee "$OUT_DIR/image-note.txt"
fi

echo "== Release workflow validation =="
if [ -f .github/workflows/release.yml ]; then
  echo "release workflow present"
else
  echo "missing .github/workflows/release.yml" >&2
  exit 1
fi

echo "== Dry run complete (no publish, no tag) =="
ls -la "$OUT_DIR" | tee "$LOG_DIR/release-dry-run.log"
