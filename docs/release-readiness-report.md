# Release Readiness Report

Version: `v0.1.0-rc.1`
Verdict: **NO-GO**
Date: 2026-12-21 (updated continuation 8)

## Summary
A working Rails SaaS Kit foundation exists on `work/release-readiness`. Core tenancy/auth/billing/API/admin primitives exist with baseline tests and TenantGuard integration. Continuation 7 added email-change-with-verification (current-password required, Devise reconfirmable, confirmation token completes change) and a request spec proving session revocation invalidates a previously established session cookie. Full M0-M13 scope is not complete and `make verify` has not been executed end-to-end.

## Evidence (continuation 8, 2026-12-21)
- Fixed missing tenant-owned model classes `IdempotencyKey`, `WebhookEndpoint`, `WebhookDelivery` (schema/associations existed; missing classes were a real runtime bug for idempotency/org-destroy paths).
- Added automated TenantGuard negative-fixture proof: `spec/integration/tenantguard_negative_fixture_spec.rb` scans `spec/fixtures/tenantguard_unsafe/unsafe_projects_controller.rb` with real TenantGuard analyzer and asserts TG001/high is reported.
- Added quota concurrency proof: `spec/integration/quota_concurrency_spec.rb` (2 threads, project limit 1) => exactly 1 project created.
- Verification: targeted new specs 2 examples, 0 failures; full RSpec **73 examples, 0 failures**; rubocop clean on changed files.
- Not run this session: full `make verify`, Docker image build/e2e, gitleaks/trivy scans, docs build, benchmark, full browser E2E matrix, CI confirmation.

## Evidence (continuation 7, 2026-12-21)
- Targeted specs: 19 examples, 0 failures (`spec/requests/account_security_spec.rb`, `spec/requests/auth_lifecycle_spec.rb`).
- Full RSpec: **71 examples, 0 failures** (`DATABASE_HOST=127.0.0.1 DATABASE_PORT=55432 DATABASE_USERNAME=rails_saas_kit DATABASE_PASSWORD=rails_saas_kit DISABLE_SPRING=1 bundle exec rspec --format progress`).
- `make lint`: 130 files inspected, no offenses.
- `make test`: 60 examples, 0 failures.
- `make test-integration`: 3 examples, 0 failures.
- `make test-isolation`: 7 examples, 0 failures.
- `make tenantguard-audit`: static audit 0 findings; DB audit 0 high/critical (LOW RLS-not-enabled only, defense-in-depth).
- New behavior verified: email change rejected without current password; unconfirmed email stored/original preserved; reconfirmation token confirms new email; old session cookie rejected after session revocation.

## Evidence (continuation 6, 2026-12-21)
- Invitation acceptance hardened (locked org row, pending-state recheck, invited-email match, seat-limit neutral for pending->active). Session revocation added (`sessions_invalidated_at` salt invalidation, controller + UI). 66 examples, 0 failures; lint clean; TenantGuard 0 high/critical.

## Evidence (continuation 5, 2026-12-21)
- Fixed org-policy authorization bug (`ApplicationPolicy#same_org?` for `Organization` records). Added transactional owner-only ownership transfer flow. 65 examples, 0 failures.

## Evidence (continuation 4, 2026-12-21)
- RSpec full suite: 58 examples, 0 failures. MFA challenge hardening; invitation suspended-org block; admin cannot promote to owner / modify owner; self role/removal blocked; recovery-code regeneration and deletion request require current password.

## Evidence (continuation 3, 2026-12-21)
- RSpec full suite: 45 examples, 0 failures. Request specs for invitations/admin boundary/quota/org switching. Bug fixes: API quota limit response, org switch active-member scoping.

## Evidence (continuation 2, 2026-12-21)
- RSpec 27 examples, 0 failures. Integration 3, Isolation 7, E2E smoke 1. Zeitwerk good. Brakeman 0 warnings (1 ignored EX-002). Bundler Audit clean.

## Evidence (continuation 1, 2026-12-21)
- TenantGuard static audit 0 findings; DB audit 0 high/critical (LOW RLS-not-enabled). Billing event tenant nullability hardened.

## Milestone status
See `docs/release-status.json`. M0-M12 remain in progress; M13 remains pending. No milestone is release-complete.

## Blocking gaps
- Full `make verify` not run end-to-end (docker build, gitleaks/trivy/container scans, docs build, release dry-run, full browser E2E matrix not fully executed in this session).
- M1-M12 acceptance criteria incomplete (see `docs/progress.md`).
- CI/PR checks not confirmed for this session's final commit.
- Gitleaks/Trivy/image scans not fully executed in this session.
- No verified screenshots / full functional browser E2E / benchmarks evidence.
- RLS defense-in-depth not enabled (TenantGuard LOW findings); decision documented in threat model.
- Ruby runtime CVE warning (Brakeman) is environment-constrained; deployment requires patched Ruby >=4.0.10.

## Exceptions
- EX-001: foundation incomplete for release.
- EX-002: Ruby 4.0.8 runtime CVE flagged by Brakeman; narrow ignore documented, patched runtime required for deployment.
