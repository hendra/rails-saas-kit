# Implementation Plan

## Approach
Build a Rails modular monolith in milestone order, keeping tenant isolation and security gates real from the start.

## Milestone map

- M0 Foundation: Rails app, Docker/Postgres, Makefile, bin/setup, docs skeleton, CI scaffolding.
- M1 Auth: Devise + confirmation/reset/lockable + TOTP MFA + recovery codes + account lifecycle.
- M2 Tenancy: Organization/Membership/Invitation, tenant context, scoped queries, composite FK constraints.
- M3 Authorization/Audit: Pundit policies, role matrix, append-only AuditEvent.
- M4 Billing: PlanCatalog, fake adapter, Stripe boundary, signed/idempotent webhooks.
- M5 Quotas: limit checks, usage records, rate limiting.
- M6 Jobs/Files/Notifications: Solid Queue jobs, Active Storage, notifications, Action Cable/polling.
- M7 UI: marketing/dashboard/resources/billing/admin views, Hotwire/Tailwind, screenshots.
- M8 Admin: system-admin namespace, org/user/job/audit views.
- M9 API: versioned JSON API, API keys, idempotency, OpenAPI, generators.
- M10 TenantGuard: pinned gem, config, static+DB audit, isolation tests, CI gate.
- M11 Security/Ops: threat model, Brakeman/bundler-audit/gitleaks/trivy, health/metrics/logging, backup/restore.
- M12 E2E/Docs/Packaging: full browser flow, benchmarks, Docker/Kamal, Starlight docs.
- M13 Release: CI workflows, GitHub metadata/templates, release dry-run, PR/evidence.

## Current execution order
1. Stabilize bootstrap (tests/lint/boot) - done for baseline.
2. Complete M1-M5 hardening and tests.
3. Complete M6-M9 product/API surfaces.
4. Complete M10-M12 evidence and gates.
5. Complete M13 CI/release readiness.
