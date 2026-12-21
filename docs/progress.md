# Progress

## Current state (2026-12-21)

Branch: `work/release-readiness`
Base: `main` (initial commit 8673357)

### Completed in this session
- Bootstrapped Rails 8.1.4.1 app (Ruby 4.0.8) with PostgreSQL, Tailwind, Solid Queue/Cache/Cable.
- Added core domain models: User (Devise + confirmable/lockable/trackable + TOTP MFA + recovery codes), Organization, Membership, Invitation, Project, Task, AuditEvent, Notification, ApiKey, Subscription, BillingEvent, UsageRecord, IdempotencyKey, WebhookEndpoint/WebhookDelivery.
- Added tenant scoping concern (`TenantOwned`), request context (`Current`, `TenantContext`), Pundit policies, and role-based access.
- Added billing adapter layer (fake + Stripe boundary), idempotent signed webhook endpoint.
- Added API v1 (projects/tasks/me) with API key auth and idempotency key support.
- Added admin namespace (system-admin only) for orgs/users/jobs/audit.
- Added baseline UI (Tailwind) for marketing, dashboard, orgs, projects/tasks, members, invitations, billing, audit, notifications, account/MFA.
- Added TenantGuard (pinned git tag `v0.1.0-rc.2`) config and audit script.
- Added Makefile targets and verification scripts.
- Added Astro Starlight docs skeleton (`docs-site/`).
- Added RSpec tests: model, request auth, integration billing webhook, isolation (cross-tenant), system smoke.

### Verification evidence
- `bundle exec rspec --exclude-pattern "spec/integration/**/*_spec.rb,spec/isolation/**/*_spec.rb,spec/system/**/*_spec.rb"`: 10 examples, 0 failures (after user spec fix)
- `bundle exec rspec spec/integration spec/isolation`: 9 examples, 0 failures
- `bundle exec rspec spec/system`: 1 example, 0 failures
- `bundle exec rubocop`: 118 files inspected, no offenses
- `bundle exec tenantguard audit --path app --format text --fail-on high`: 0 findings
- `bundle exec tenantguard audit-db --format text --fail-on high` (Rails context): LOW RLS-not-enabled findings only (no high/critical)

### Known gaps / next tasks
- M0-M13 are not complete. This is a bootstrap foundation, not release-ready.
- Need full M1 flows: email verification end-to-end tests, password reset tests, account email change flow, session revocation, OAuth adapter stubs, rate limiting (rack-attack) wiring.
- Need full M2/M3 hardening: membership/invitation edge-case tests, owner-transfer flow, audit coverage for all sensitive actions, admin audit completeness.
- Need M4/M5 completeness: plan catalog config, quota service with atomic reservations, usage dashboard, rate limits, Stripe test-mode verification evidence.
- Need M6: real job classes, notification delivery, file upload UI + authorization tests, Action Cable/polling decision.
- Need M7: polished UI, screenshots, system tests for full flows.
- Need M8: admin controls/tests completeness.
- Need M9: OpenAPI spec, API pagination/errors, generators, outbound webhooks.
- Need M10: full TenantGuard evidence in verify pipeline, negative fixture, DB audit in CI.
- Need M11: threat model depth, security scans in CI, observability wiring, backup/restore evidence.
- Need M12: full E2E/browser matrix, benchmarks, docker e2e, docs completeness.
- Need M13: GitHub Actions CI (8 named jobs), PR templates, CODEOWNERS, Dependabot, branch protection/release workflow evidence.
- Fix Devise/Rails 8.1 deprecation warnings in routing (from Devise).
- System test uses rack_test (Chrome/Selenium invalid-URL issue in this env); add real browser run in CI.

### How to resume
1. `cd /mnt/68f5cc2b-7ab2-4814-b7f9-4eabad55e099/data/projects/rails-saas-kit`
2. `git checkout work/release-readiness`
3. `bin/setup`
4. Read `docs/progress.md` and `docs/release-status.json`
5. Continue with the first unfinished milestone gaps above.
