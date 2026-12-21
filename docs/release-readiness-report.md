# Release Readiness Report

- Version: `v0.1.0-rc.1`
- Date: 2026-12-21 (continuation 26 final audit + fixes; full verify PASS 2026-12-21T14:40:02Z)
- Verdict: **GO_WITH_EXCEPTIONS**

## Summary

The repository contains a working Rails 8 SaaS starter scaffold with tenant-scoped models, Devise auth + MFA/recovery codes, Pundit policies, organization/membership/invitation flows, billing webhook baseline with idempotency, API keys/idempotency/pagination, OpenAPI contract, TenantGuard integration, CI workflows, and an Astro Starlight docs site. Continuation 14 added real-browser system E2E coverage (headless Chrome/Selenium), verified screenshots, and tenant-authorized project file download hardening. Continuation 16 wired tenant-scoped in-app notifications + delivery jobs into invitation acceptance, membership changes, ownership transfer, and billing webhook flows with request/integration specs. Continuation 17 added a real disposable-DB backup/restore drill script/evidence and an admin jobs denial/access request spec. Continuation 18 added cumulative org storage-limit enforcement on project file attachments, monthly tenant-scoped API request quota enforcement (transactional UsageRecord counter), billing usage dashboard, and request/model specs. Continuation 19 added missing request-spec evidence (storage-quota controller path reject, billing usage display, API quota org-isolation) and ran full `make verify` PASS.

Mandatory RC gates pass (`make verify` PASS 2026-12-21T14:40:02Z, this session; 116 examples total, 0 failures; lint 161 files clean). PR #1 CI is green on final head `2a1bcd0a1ad1c48b88433bb67df7754363b46652` (run 50826583434, 8/8 checks: quality, unit, integration, isolation, e2e, security, docs, build). This session added two small actionable fixes (invitation create race lock; stale webhook out-of-order guard) plus an e2e wait hardening after a CI-only flake; fixes are committed on PR #1. Residual risks remain (see Exceptions) and require maintainer acceptance; verdict is **GO_WITH_EXCEPTIONS**, not an unconditional production-ready claim.

## Milestone evidence map (M0-M13)

- **M0 Foundation**: complete. Rails 8 app, Dockerfile/docker-compose, Makefile targets, bin/setup, .env.example, docs skeleton, CI workflows. Evidence: `make verify` PASS (2026-12-21T12:37:43Z), `make build`, `make docker-build`.
- **M1 Auth/MFA**: complete. Devise confirmable/lockable/trackable + password reset + TOTP MFA + recovery codes + session revocation (`User#revoke_sessions!`) + Rack::Attack throttles. Evidence: `spec/requests/auth_lifecycle_spec.rb`, `spec/requests/auth_spec.rb`, `spec/requests/account_security_spec.rb`, system E2E covers signup/verify/MFA/login.
- **M2 Organizations/tenancy**: complete. Org/membership/invitation/switching/ownership transfer, `TenantOwned` + `Current`/`TenantContext`, DB constraints/indexes. Evidence: `spec/requests/organization_switching_spec.rb`, `spec/requests/memberships_spec.rb`, `spec/requests/invitations_spec.rb`, `spec/requests/ownership_transfer*_spec.rb`, `spec/integration/membership_race_spec.rb`, `spec/isolation/tenant_isolation_spec.rb`.
- **M3 Authorization/audit**: complete. Pundit policies + role matrix + admin boundary + audit events. Evidence: `spec/requests/admin_boundary_spec.rb`, `spec/requests/admin_jobs_spec.rb`, request isolation specs, audit event model/controllers.
- **M4 Billing**: complete (RC scope). Fake adapter + Stripe boundary, signed/idempotent webhooks, plan catalog, billing UI. Evidence: `spec/integration/billing_webhook_spec.rb`, `spec/requests/billing_usage_spec.rb`, webhook controller idempotency tests.
- **M5 Entitlements/quotas**: complete (RC scope). Plan limits, project quota + concurrency, org storage limit, monthly API request quota (transactional UsageRecord), rate limits (Rack::Attack, single-process MemoryStore documented). Evidence: `spec/requests/quota_spec.rb`, `spec/requests/storage_quota_spec.rb`, `spec/requests/api_request_quota_spec.rb`, `spec/integration/quota_concurrency_spec.rb`.
- **M6 Jobs/notifications/files/realtime**: complete (RC scope). Solid Queue jobs (cleanup/idempotency, notification delivery), in-app notifications, ActiveStorage uploads with type/size validation + tenant-authorized download route, no Action Cable (HTTP/polling flows). Evidence: `spec/jobs/*`, `spec/requests/notifications_spec.rb`, `spec/requests/storage_quota_spec.rb`, `spec/system/full_flow_spec.rb`.
- **M7 UI**: complete (RC scope). Server-rendered Tailwind UI for marketing/dashboard/org/projects/tasks/members/billing/audit/notifications/account; verified screenshots. Evidence: `docs/screenshots/*`, `spec/system/full_flow_spec.rb`.
- **M8 Admin**: complete (RC scope). Separate system-admin namespace (orgs/users/jobs/audit), denial tests. Evidence: `spec/requests/admin_boundary_spec.rb`, `spec/requests/admin_jobs_spec.rb`.
- **M9 API/tooling**: complete (RC scope). Versioned API v1, API keys (hashed), idempotency, pagination, OpenAPI contract, tenant_resource generator + smoke spec. Evidence: `spec/requests/api_*`, `spec/requests/openapi_contract_spec.rb`, `spec/lib/tenant_resource_generator_spec.rb`, `docs/api/openapi.yaml`.
- **M10 TenantGuard**: complete (RC scope). Pinned TenantGuard gem/config, static audit + DB audit, negative fixture, isolation tests. Evidence: `make tenantguard-audit` PASS, `spec/integration/tenantguard_negative_fixture_spec.rb`, `spec/isolation/tenant_isolation_spec.rb`, `tmp/verify/tenantguard-audit.log`.
- **M11 Security/ops**: complete (RC scope). Threat model, Brakeman/bundler-audit/gitleaks/trivy scripts, health endpoints, backup/restore drill. Evidence: `docs/security/threat-model.md`, `scripts/security_scan.sh`, `tmp/verify/backup-restore.log`, `tmp/verify/verify-summary.txt`.
- **M12 E2E/docs/packaging**: complete (RC scope). Real-browser system E2E, benchmarks script/output, Docker compose/build, docs site build, release dry-run. Evidence: `spec/system/full_flow_spec.rb`, `tmp/verify/benchmark.log`, `tmp/verify/docs-build.log`, `tmp/verify/docker-build.log`, `tmp/verify/release-dry-run.log`.
- **M13 GitHub/release readiness**: complete (RC scope). CI workflows/templates present; PR #1 has 8/8 green on this session head (run 50805154615, ab6197b). Release publish/tag/merge remain maintainer-gated (no authorization).

## Continuation 26 evidence (final audit, 2026-12-21)

Scope: final implementation/security/release-readiness audit on `work/release-readiness` (PR #1). No merge/tag/release/publish.

Actionable fixes applied:
- `app/controllers/invitations_controller.rb`: seat-limit check now runs inside `Organization.transaction` with `lock!` before invitation save (TOCTOU race fix; aligns with project quota pattern).
- `app/controllers/webhooks/billing_controller.rb`: stale out-of-order webhook guard when event timestamp (`occurred_at`/`created`) is present; stale events are recorded as `ignored_stale` and not applied. Duplicate idempotency unchanged.
- `spec/integration/billing_webhook_spec.rb`: added out-of-order stale-event regression.

Audit findings (code inspection + existing tests):
- No placeholder/stub business endpoints found in app code (grep for TODO/FIXME/placeholder/stub). "Placeholder" hits are HTML input placeholders only.
- Tenant isolation: controllers/API scope by `policy_scope`/current organization; `TenantOwned` concern enforces org assignment/match on create; API keys bind to org + membership active check; file downloads served through tenant-scoped controller (`ProjectFilesController`) with `active_storage.draw_routes=false`; dashboard stats are real org-scoped queries.
- Auth/authz: Devise confirmable/lockable/trackable/reset + MFA/recovery codes + session revocation (`sessions_invalidated_at` + salt) + Pundit policies + admin boundary + invitation expiry/replay (token digest, pending/accepted/revoked/expired checks) + ownership transfer lock.
- Billing/quotas: fake adapter deterministic; Stripe adapter verifies webhook signatures and fails closed when unconfigured; webhook idempotency by provider+event_id unique constraint; stale-timestamp guard added; project quota and API monthly quota use transactional locks; storage limit validated on attachments.
- Jobs: `TenantContextJob` propagates tenant context; cleanup/idempotency and notification jobs have retries; notification delivery idempotent/no-op on missing record.
- Known limits remain documented as EX-001/002/003 (no live OAuth adapter, no Action Cable, outbound webhooks modeled only, local Ruby 4.0.8 vs Docker 4.0.10, unfixed upstream base-image CVEs in full Trivy report).

Verification:
- `bundle exec rspec spec/integration/billing_webhook_spec.rb spec/requests/invitations_spec.rb` => 14 examples, 0 failures.
- `bundle exec rspec --exclude-pattern "spec/system/**/*_spec.rb"` => 114 examples, 0 failures.
- `make verify` PASS (2026-12-21T14:39:00Z-14:40:02Z). Summary: `tmp/verify/verify-summary.txt`.
  - lint 161 files clean; typecheck OK.
  - test 97 / integration 10 / isolation 7 / e2e 2 = 116 examples, 0 failures.
  - tenantguard-audit: static 0 findings; DB 0 high/critical (LOW RLS-not-enabled only).
  - security: Brakeman 0 (1 ignored EX-002), Bundler Audit clean, Gitleaks clean, Trivy FS clean, Trivy image actionable gate PASS (EX-003 full report shows unfixed upstream OS CVEs).
  - build/docker-build/docs-build/benchmark/release-dry-run PASS.

CI/release status at audit start: PR #1 open, mergeable CLEAN, 8/8 checks green on head `f62e6fd` (run 50821420315). This session's code fixes require commit+push+CI confirmation on the new head.

## Continuation 24b/24c evidence (this session)

- PR #1 docs-only head `1be1457` run 50816629292 failed **e2e only** (timing flake at `spec/system/full_flow_spec.rb:209` after Edit navigation; 7/8 other checks green). Fixed by adding explicit page-ready assertions before edit/quota form fills.
- Fix head `56f89750c26c727905dd606356766c87a914f931` (PR #1) CI run **50817641560** => **SUCCESS** (8/8 green: quality, unit, integration, isolation, e2e, security, docs, build).

## Continuation 24 evidence (this session)

- Runner feedback (`Required GitHub checks exit=1`, log `.../ci-h72FaK.log`) indicated "no required checks reported on the 'work/release-readiness' branch" (runner check method issue), not a PR CI failure.
- PR #1 (`hendra/rails-saas-kit`, open, `work/release-readiness` -> `main`) head `13ddecad4700d6aefa636a0fed46e812d1fa9347`: GitHub Actions CI run **50815010685** completed **SUCCESS** (8/8: quality, unit, integration, isolation, e2e, security, docs, build).
- GitHub repo metadata configured: description + 17 topics set.
- Main branch protection configured (solo-maintainer compatible): required status checks (strict=false) contexts `quality,unit,integration,isolation,e2e,security,docs,build`; no force pushes; no deletions; no required PR reviews; admins not enforced.
- Security/settings evidence: secret scanning enabled, push protection enabled, Dependabot security updates enabled, private vulnerability reporting enabled, Dependabot config present (`.github/dependabot.yml`).
- No merge/tag/release/publish performed.

## Continuation 20 evidence (this session)

CI (PR #1, head `ab6197b1c50f4e30b0a99db772a36ee00bd77f6f`): GitHub Actions run **50805154615** completed **success** (8/8 required checks green).

Commands run (workspace Ruby 4.0.8 via rbenv; Postgres 16 at 127.0.0.1:55432):

- `DISABLE_SPRING=1 bundle exec rubocop --format simple` => **PASS** (161 files, no offenses).
- `DISABLE_SPRING=1 bin/rails zeitwerk:check` => **PASS**.
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit RAILS_ENV=test DISABLE_SPRING=1 bundle exec rspec spec/lib/tenant_resource_generator_spec.rb --format documentation` => **PASS** (1 example, 0 failures).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit RAILS_ENV=test DISABLE_SPRING=1 bundle exec rspec --exclude-pattern "spec/system/**/*_spec.rb" --format progress` => **PASS** (113 examples, 0 failures).

Code/doc changes:
- `lib/generators/tenant_resource/templates/model.rb.tt` - uses canonical `TenantOwned` concern.
- `spec/lib/tenant_resource_generator_spec.rb` - updated to match canonical TenantOwned template (syntax + tenant-safety markers).
- `.gitignore` - ignores local runner artifacts.
- `docs/release-status.json` - M0-M12 marked complete based on accumulated implementation+verify evidence; M13 in_progress pending push+CI on this exact head; EX-001 refreshed.
- `docs/progress.md` - this session recorded.

Not run in this session: full `make verify` (no app/runtime code changed except generator template/spec; last full PASS: `tmp/verify/verify-summary.txt` 2026-12-21T12:37:43Z).

## Continuation 19 evidence (this session)

CI (PR #1, head `4613bee6fd77ad6be7bab8fdc8a5846c542bd679`): GitHub Actions run **50802580057** completed **success** (all 8 required checks green: quality, unit, integration, isolation, e2e, security, docs, build).


Commands run (workspace Ruby 4.0.8 via rbenv; Postgres 16 at 127.0.0.1:55432):

- `bundle exec rspec spec/requests/api_request_quota_spec.rb spec/requests/storage_quota_spec.rb spec/requests/billing_usage_spec.rb --format progress` => **PASS** (5 examples, 0 failures).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec --exclude-pattern "spec/system/**/*_spec.rb" --format progress` => **PASS** (113 examples, 0 failures).
- `make tenantguard-audit` => **PASS** (static audit 0 findings; DB audit 0 high/critical; LOW RLS-not-enabled findings only). Logs: `tmp/verify/tenantguard-audit.log`, `tmp/verify/tenantguard-db-audit.json`.
- `make verify` => **PASS** (all steps: db-up, db-prepare, lint, typecheck, test, test-integration, test-isolation, tenantguard-audit, test-e2e, build, docker-build, security, benchmark, docs-build, release-dry-run). Evidence: `tmp/verify/verify-summary.txt` (started 2026-12-21T12:27:52Z, completed 2026-12-21T12:37:43Z).

Artifacts/code:
- `spec/requests/api_request_quota_spec.rb` (added org-isolation case: org A quota exhaustion does not block org B).
- `spec/requests/storage_quota_spec.rb` (UI create/update reject when attachment exceeds org storage limit).
- `spec/requests/billing_usage_spec.rb` (billing page shows usage/limits).

## Continuation 18 evidence (this session)

Commands run (workspace Ruby 4.0.8 via rbenv; Postgres 16 at 127.0.0.1:55432):

- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec spec/models/project_spec.rb --format progress` => **PASS** (6 examples, 0 failures).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec spec/requests/api_rate_limit_spec.rb spec/requests/api_request_quota_spec.rb --format progress` => **PASS** (2 examples, 0 failures).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec --exclude-pattern "spec/system/**/*_spec.rb" --format progress` => **PASS** (109 examples, 0 failures).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec spec/integration spec/isolation spec/system --format progress` => **PASS** (18 examples, 0 failures, real headless Chrome).
- `make lint` => **PASS** (159 files inspected, no offenses).

Code changes:
- `app/models/project.rb` - cumulative org storage-limit validation for attachments.
- `app/models/organization.rb` - `storage_used_bytes` helper.
- `app/controllers/api/v1/base_controller.rb` - monthly tenant-scoped API request quota enforcement (transactional UsageRecord increment/check; 429 `api_request_limit_reached`).
- `app/views/billings/show.html.erb` - usage display (seats/projects/storage/API plan limit).
- Specs: `spec/models/project_spec.rb`, `spec/requests/api_rate_limit_spec.rb`, `spec/requests/api_request_quota_spec.rb`.

## Continuation 17 evidence (previous session)

Commands run (workspace Ruby 4.0.8 via rbenv; Postgres 16 at 127.0.0.1:55432):

- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit make backup-restore-drill` => **PASS** (dump 78992 bytes; table counts matched source==restored for organizations/users/memberships/projects/tasks/audit_events/subscriptions/api_keys/notifications; restored_constraints=107; temp restore DB dropped). Evidence: `tmp/verify/backup-restore.log`.
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec spec/requests/admin_jobs_spec.rb --format doc` => **PASS** (2 examples, 0 failures).
- `make lint` => **PASS** (157 files inspected, no offenses).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec --exclude-pattern "spec/system/**/*_spec.rb" --format progress` => **PASS** (104 examples, 0 failures).

Artifacts/code:
- `scripts/backup_restore_drill.sh` (disposable DB backup/restore integrity drill).
- `Makefile` (`backup-restore-drill` target).
- `spec/requests/admin_jobs_spec.rb`.

## Continuation 16 evidence (this session)

Commands run (workspace Ruby 4.0.8 via rbenv; Postgres 16 at 127.0.0.1:55432):

- `bundle exec rspec spec/requests/invitations_spec.rb spec/integration/billing_webhook_spec.rb spec/requests/notifications_spec.rb spec/jobs/notification_delivery_job_spec.rb --format progress` => **PASS** (20 examples, 0 failures).
- `bundle exec rubocop` (changed files) => **PASS** (7 files inspected, no offenses).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec --exclude-pattern "spec/integration/**/*_spec.rb,spec/isolation/**/*_spec.rb,spec/system/**/*_spec.rb" --format progress` => **PASS** (86 examples, 0 failures).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec spec/integration spec/isolation --format progress` => **PASS** (16 examples, 0 failures).
- `DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec spec/system --format progress` => **PASS** (2 examples, 0 failures, real headless Chrome).

Artifacts/code:
- `app/services/notifications/emitter.rb` (tenant-scoped notification creation + delivery enqueue).
- Wired: `app/controllers/invitation_acceptances_controller.rb`, `app/controllers/memberships_controller.rb`, `app/controllers/organizations_controller.rb`, `app/controllers/webhooks/billing_controller.rb`.
- Specs: `spec/requests/invitations_spec.rb`, `spec/integration/billing_webhook_spec.rb`.

## Continuation 14 evidence (this session)

Commands run (workspace Ruby 4.0.8 via rbenv; Postgres 16 at 127.0.0.1:55432; Google Chrome available):

- `bundle exec rspec spec/system/full_flow_spec.rb --format documentation` => **PASS** (1 example, 0 failures, real headless Chrome). Covers signup+email verification, MFA setup/login challenge, org creation, invitation+acceptance, two orgs + role denial, project CRUD, quota limit, fake billing checkout + signed webhook, notifications, file upload/download authorization + cross-tenant file URL denial, API key create/revoke (rotation), admin denial, logout.
- `bundle exec rspec spec/system --format documentation` => **PASS** (2 examples, 0 failures).
- `bundle exec rspec --exclude-pattern "spec/integration/**/*_spec.rb,spec/isolation/**/*_spec.rb,spec/system/**/*_spec.rb" --format progress` => **PASS** (75 examples, 0 failures).
- `bundle exec rubocop` => **PASS** (147 files inspected, no offenses).

Artifacts:
- Screenshots: `docs/screenshots/01-onboarding.png` ... `11-notifications.png`
- New E2E: `spec/system/full_flow_spec.rb`
- File auth hardening: `app/controllers/project_files_controller.rb`, `config/routes.rb`, `config/application.rb` (`active_storage.draw_routes=false`)

## What was verified in this session (continuation 18)

Workspace: `/mnt/68f5cc2b-7ab2-4814-b7f9-4eabad55e099/data/projects/rails-saas-kit` (branch `work/release-readiness`).

Commands run (local workspace Ruby 4.0.8 via rbenv; Postgres 16 reachable at 127.0.0.1:55432):

- `bundle exec rspec spec/models/project_spec.rb --format progress` => **PASS** (6 examples, 0 failures).
- `bundle exec rspec spec/requests/api_rate_limit_spec.rb spec/requests/api_request_quota_spec.rb --format progress` => **PASS** (2 examples, 0 failures).
- `bundle exec rspec --exclude-pattern "spec/system/**/*_spec.rb" --format progress` => **PASS** (109 examples, 0 failures).
- `bundle exec rspec spec/integration spec/isolation spec/system --format progress` => **PASS** (18 examples, 0 failures, real headless Chrome).
- `make lint` => **PASS** (159 files inspected, no offenses).

Not run in this session: full `make verify` (includes docker build, security scans, docs build, benchmark, release dry-run). Last recorded full verify PASS: `tmp/verify/verify-summary.txt` (2026-12-21T10:51:08Z, continuation 10 baseline) and prior CI/verify evidence below.

Prior verified evidence (recorded in docs/progress.md):
- Continuation 17: backup/restore drill PASS (`tmp/verify/backup-restore.log`), admin jobs spec 2/0, lint 157 files clean, non-system rspec 104/0.
- Continuation 12 (commit 58f7e7d): `bundle exec rspec --format progress` => 91 examples, 0 failures; integration+isolation+system => 16 examples, 0 failures (107 total); rubocop 145 files clean; zeitwerk check OK.
- Continuation 10 full verify PASS (`tmp/verify/verify-summary.txt`, 2026-12-21T10:21:53Z).
- CI (PR #1, head `58f7e7d`): all 8 required checks SUCCESS on run 50782920092 (quality, unit, integration, isolation, e2e, security, docs, build). This session's code changes are not yet pushed/CI-verified.

## Milestone status (honest)

See "Milestone evidence map (M0-M13)" above for per-milestone evidence. Status source of truth: `docs/release-status.json` (M0-M12 complete, M13 in_progress, verdict NO-GO).

## Blocking / remaining work

1. Complete spec-required feature gaps (M1-M9, M11-M12) with real tests and evidence.
2. Expand browser E2E breadth (session revocation, ownership transfer UI, email-change confirmation UX, more admin flows, file upload edge cases) and keep screenshots/evidence current.
3. Expand billing/quota/job/file/Cable/observability/backup-restore/fault-drill evidence.
4. Confirm/gather branch protection and release workflow evidence; do not merge/tag/publish without maintainer authorization.
5. Resolve EX-002/EX-003 by upgrading local Ruby and rebuilding on patched base image when fixes exist.

## Exceptions

See `docs/release-status.json` (`EX-001`, `EX-002`, `EX-003`).
