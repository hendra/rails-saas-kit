# Release Readiness Report

Version: `v0.1.0-rc.1`
Verdict: **NO-GO**
Date: 2026-12-21 (updated continuation 9)

## Summary
A working Rails SaaS Kit foundation exists on `work/release-readiness`. Core tenancy/auth/billing/API/admin primitives exist with baseline tests, TenantGuard integration, Docker/docs/benchmark/release-dry-run scripts, and CI workflow names matching the required gates. This session fixed real verify blockers (benchmark require, Dockerfile .ruby-version copy, test gems in prod image, docs-site vulnerable deps) and collected fresh evidence. The full spec (M0-M13) is not complete and `make verify` is not fully green due to upstream base-image/runtime CVEs.

## Evidence (continuation 9, 2026-12-21)
- Baseline: `make lint` PASS (138 files, 0 offenses). `make typecheck` / zeitwerk PASS. Full RSpec PASS (**79 examples, 0 failures**; 78 non-system + 1 system).
- `make test-integration` PASS (3 examples). `make test-isolation` PASS (7 examples). `make test-e2e` PASS (1 example).
- `make tenantguard-audit` PASS (static 0 findings; DB 0 high/critical; LOW RLS-not-enabled only, defense-in-depth gap).
- `make build` PASS (assets precompile + `boot ok`).
- `make benchmark` PASS after fix (removed unused `require "benchmark"` which is not a default gem on Ruby 4.0; added `fileutils`/`securerandom`). Real numbers in `tmp/verify/benchmark.json` (single-process local disposable DB, not production claim): scoped projects list p50 0.462ms / p95 0.471ms / p99 0.474ms; project CRUD p50 7.684ms / p95 8.877ms / p99 19.438ms; API-style list payload p50 0.506ms / p95 0.624ms / p99 0.862ms (50 iterations, 10 warmup, 200 seeded projects).
- `make docs-build` PASS (Astro/Starlight 18 pages built).
- `make docker-build` PASS after fix (Dockerfile now copies `.ruby-version` required by Gemfile `ruby file:`; also excludes test gems from prod image via `BUNDLE_WITHOUT="development:test"` and runs `apt-get upgrade` in base stage).
- `make release-dry-run` PASS (source archive + SHA256SUMS + image ref in `tmp/release-dry-run/`; SBOM skipped because syft not installed).
- `make security` **PARTIAL FAIL** (real scans, no gate weakening):
  - Brakeman: PASS (0 warnings, 1 ignored) - EX-002 Ruby 4.0.8 runtime CVE.
  - Bundler Audit: PASS (no vulnerabilities found).
  - Gitleaks: PASS (no leaks found, 14 commits scanned).
  - Trivy FS: PASS (0 HIGH/CRITICAL; docs-site/package-lock.json clean after dependency upgrade to astro 7.5.2 / @astrojs/starlight 0.43.3 / sharp 0.35.6; Gemfile.lock clean; Dockerfile 0 misconfigs).
  - Trivy image: FAIL (upstream/base-image findings). Remaining: Ruby default gem `json 2.18.0` in ruby:4.0.8-slim (CVE-2026-33210, fixed in 2.18.3 but default gem baked into pinned Ruby base image); Go stdlib vulns in `thrust` binary shipped by base image; Debian `perl`/`util-linux` HIGH findings marked affected with no fixed version available at scan time. Remediated in this session: removed test gems from image (eliminated capybara fixture secret finding) and applied apt upgrade (eliminated zlib finding).

## Previous evidence (selected)
- Continuation 8: missing `IdempotencyKey`/`WebhookEndpoint`/`WebhookDelivery` tenant-owned model classes fixed; TenantGuard negative-fixture spec and quota concurrency spec added; 73 examples.
- Continuation 7: email-change-with-verification + session revocation proof; 71 examples.
- Continuation 6: invitation acceptance hardening + session revocation; 66 examples.
- Continuation 5: org-policy `same_org?` fix + transactional ownership transfer; 65 examples.
- Full details: `docs/progress.md`.

## Milestone status
See `docs/release-status.json`. M0-M12 remain in progress; M13 remains pending. No milestone is release-complete.

## Blocking gaps
- `make verify` not fully green: Trivy image scan fails on upstream/base-image/runtime CVEs (EX-003 / EX-002 related). Full verify script was not executed as a single clean end-to-end PASS run after fixes.
- M1-M12 acceptance criteria incomplete (see `docs/progress.md` and spec): full auth lifecycle edge cases, ownership-transfer race evidence, complete billing state machine proof, quota atomicity across all paths/jobs, real job/file/Action Cable behavior tests, polished UI/verified screenshots, admin completeness, OpenAPI generation/validation against real responses, generator compile/smoke test in clean temp app, full TenantGuard matrix/negative fixture in verify pipeline, observability/backup-restore fault drills, full browser E2E matrix, deeper benchmarks, clean-clone install proof.
- M13 pending: CI/PR checks not confirmed for this session's final commit; no branch protection/release workflow evidence update; no release publication.
- SBOM generation skipped (syft not installed).
- RLS defense-in-depth not enabled (TenantGuard LOW findings); decision documented.

## Exceptions
- EX-001: foundation incomplete for release.
- EX-002: Ruby 4.0.8 runtime CVE flagged by Brakeman; narrow ignore documented, patched runtime required for deployment.
- EX-003: Trivy image scan base-image/runtime CVEs (json default gem in Ruby 4.0.8 base image, thrust Go stdlib, perl/util-linux no-fix) block image scan gate until upstream/base image is patched.

## Next maintainer actions
1. Upgrade Ruby/base image to patched release (resolves EX-002/EX-003 root cause), rebuild image, rerun `make security` and `make verify`.
2. Continue milestone implementation/evidence (M1-M12 gaps above), then M13 PR/CI/protection/release-readiness evidence.
3. Do not merge/tag/publish without explicit maintainer authorization and green required checks on the final commit.
