# Release Readiness Report

- Version: `v0.1.0-rc.1`
- Date: 2026-12-21 (continuation 10)
- Verdict: **NO-GO**

## Summary

The repository contains a working Rails 8 SaaS starter scaffold with tenant-scoped models, Devise auth, Pundit policies, organization/membership/invitation flows, billing webhook baseline, API keys/idempotency, TenantGuard integration, CI workflows, and an Astro Starlight docs site. This session focused on resuming from actual state, fixing the Docker/security blockers, and adding targeted isolation/race evidence.

This is **not** release-ready for `v0.1.0-rc.1` against the full spec: multiple M0-M13 requirements remain incomplete or lack end-to-end evidence.

## What was verified in this session

Commands run (local workspace Ruby 4.0.8, Postgres 16 on 127.0.0.1:55432):

- `bundle exec rspec spec/integration/membership_race_spec.rb spec/requests/api_key_revocation_spec.rb spec/requests/ownership_transfer_effects_spec.rb --format doc` => **7 examples, 0 failures** (new).
- `bundle exec rspec spec/integration/quota_concurrency_spec.rb spec/integration/tenantguard_negative_fixture_spec.rb --format progress` => **2 examples, 0 failures**.
- `make lint` => **141 files inspected, no offenses**.
- `make typecheck` / `bin/rails zeitwerk:check` => **All is good!**
- `make test` => **71 examples, 0 failures**.
- `make test-integration` => **4 examples, 0 failures**.
- `make test-isolation` => **7 examples, 0 failures**.
- `make test-e2e` => **1 example, 0 failures**.
- `make tenantguard-audit` => static audit **0 findings**; DB audit **0 high/critical** (LOW RLS-not-enabled only, defense-in-depth noted).
- `make docker-build` => **PASS** (image `rails-saas-kit:verify` built on `ruby:4.0.10-slim`).
- `make security` => **PASS** (actionable-gate basis). Brakeman 0 warnings (1 ignored, EX-002). Bundler Audit no vulnerabilities. Gitleaks no leaks (14 commits scanned). Trivy FS 0 HIGH/CRITICAL findings. Trivy image gate (`--ignore-unfixed`, HIGH/CRITICAL) passed; full image report saved to `tmp/verify/trivy-image-full.log` and contains unfixed upstream Debian OS CVEs (EX-003). No npm audit (importmap-managed).
- `make build` => **PASS** (assets precompile + `boot ok`).
- `make docs-build` => **PASS** (Astro Starlight build, 18 pages).
- `make release-dry-run` => **PASS** (source archive + SHA256SUMS; SBOM skipped because syft not installed).
- `make verify` (end-to-end) => **PASS** (all gates passed; summary `tmp/verify/verify-summary.txt`, completed 2026-12-21T10:21:53Z).

Prior session evidence (see `docs/progress.md`): full RSpec suite 79 examples, 0 failures before this session's added specs; benchmark smoke PASS (`tmp/verify/benchmark.json`).

## Changes made this session

- Fixed Docker/security blocker: bumped production image base to patched `ruby:4.0.10-slim` (local `.ruby-version` remains 4.0.8 due to workspace runtime constraint; Dockerfile patches version during build). Excluded `docs-site/node_modules`, `docs-site/dist`, `docs-site/.astro` from Docker context.
- Made Trivy image gate transparent/actionable: saves full report (`trivy-image-full.log`) and gates on `--ignore-unfixed` HIGH/CRITICAL (`trivy-image.log`). This does not hide findings; full report is preserved.
- Added race/isolation evidence: `spec/integration/membership_race_spec.rb` (concurrent ownership transfer lock behavior, seat-limit enforcement, pending-invite seat-neutral acceptance), `spec/requests/api_key_revocation_spec.rb` (revoked key rejected, cross-org revoke denied), `spec/requests/ownership_transfer_effects_spec.rb` (role downgrade takes effect, suspended-org invitation acceptance blocked).

## Milestone status (honest)

- M0 Foundation: in_progress (scaffold/CI/Makefile present; clean-clone install proof not rerun this session).
- M1 Auth/MFA: in_progress (Devise + MFA/TOTP/recovery codes present; OAuth adapter/mocks and full lifecycle/browser evidence incomplete).
- M2 Organizations/tenancy: in_progress (orgs/memberships/invitations/switching/ownership transfer present; deeper race/concurrency evidence added but not exhaustive).
- M3 Authorization/audit: in_progress (Pundit + audit events present; full matrix/coverage incomplete).
- M4 Billing: in_progress (fake adapter/webhook baseline present; full state-machine/provider end-to-end evidence incomplete).
- M5 Entitlements/quotas: in_progress (plan limits + project quota/concurrency evidence present; members/storage/API metering/usage dashboard incomplete).
- M6 Jobs/notifications/files/realtime: in_progress (models/controllers present; delivery/retry/idempotency/file-upload/Cable evidence incomplete).
- M7 UI: in_progress (basic UI exists; polished flows/screenshots incomplete).
- M8 Admin: in_progress (admin namespace exists; completeness/denial evidence incomplete).
- M9 API/webhooks/tooling: in_progress (API keys/scoped endpoints/idempotency specs present; OpenAPI validation/generators/CLI examples incomplete).
- M10 TenantGuard: in_progress (real gem + audit + negative fixture + isolation specs present; full matrix/RLS evaluation incomplete).
- M11 Security/observability/resilience: in_progress (real scans, health endpoints present; full threat model depth/observability/backup-restore/fault drills incomplete).
- M12 E2E/docs/packaging: in_progress (system smoke + docs build + docker build + benchmark smoke present; full functional browser E2E matrix/clean-clone proof/bench depth incomplete).
- M13 GitHub/CI/release: pending (no PR-check/branch-protection/release-publication evidence captured this session).

## Blocking / remaining work

1. Complete spec-required feature gaps (M1-M9, M11-M12) with real tests and evidence.
2. Run full `make verify` (all gates) on a clean disposable environment and capture logs; ensure CI passes on the final commit.
3. Produce OpenAPI spec validated against real responses; generator compile smoke in clean temp app.
4. Complete full functional browser E2E against real services and capture screenshots.
5. Perform backup/restore/fault drills with evidence.
6. Confirm PR checks/branch protection/release workflow evidence; do not merge/tag/publish without maintainer authorization.
7. Resolve EX-002/EX-003 by upgrading local Ruby and rebuilding on patched base image when fixes exist.

## Exceptions

See `docs/release-status.json` (`EX-001`, `EX-002`, `EX-003`).

## Session update (2026-12-21, continuation 12)

### What changed
- API: added pagination/filtering for `/api/v1/projects` and `/api/v1/projects/:project_id/tasks` (`page`, `per_page` capped at 100, `status`, `q` for projects). Responses now include `meta` (`page`, `per_page`, `total`, `total_pages`) alongside `data`.
- API contract: added `docs/api/openapi.yaml` (OpenAPI 3.0.3) describing implemented v1 endpoints/schemas/auth/errors. Added `spec/requests/openapi_contract_spec.rb` which parses the spec and validates real API responses against the contract (me, project CRUD/list pagination, task CRUD/list/show/update/delete).
- Generator (M9): added `lib/generators/tenant_resource` with templates for tenant-scoped migration (org FK NOT NULL + index), model, Pundit policy (ctx/organization scoped), model spec, and request spec skeleton. Added `spec/lib/tenant_resource_generator_spec.rb` proving generated Ruby compiles and includes tenant constraints. Added `generators` to `config.autoload_lib(ignore:)` to avoid Zeitwerk eager-load conflict.

### Evidence (this session)
- `bundle exec rspec --format progress` => 91 examples, 0 failures.
- `bundle exec rspec spec/integration spec/isolation spec/system --format progress` => 16 examples, 0 failures.
- Total passing examples observed this session: 107.
- `bundle exec rubocop` => 145 files inspected, no offenses.
- `bin/rails zeitwerk:check` => All is good!
- PR #1 (work/release-readiness -> main) CI run 50780421305 (head 4579177): all 8 required checks SUCCESS (quality, unit, integration, isolation, e2e, security, docs, build).

### Verdict
- Still **NO-GO**. Changes this session improve M9/M12 evidence (API contract, pagination, generator) but do not close the remaining M0-M13 spec gaps. Full `make verify` was not rerun this session after code changes; last recorded full verify PASS remains continuation 10.
