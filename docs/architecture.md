# Architecture

## Stack
- Ruby 4.0.8 (pinned in `.ruby-version`)
- Rails 8.1.4.1
- PostgreSQL (multi-db: primary/cache/queue/cable)
- Hotwire (Turbo/Stimulus), Tailwind CSS
- Devise (auth), Pundit (authorization)
- Solid Queue/Cache/Cable
- RSpec

## Domain
- `User`: global identity.
- `Organization`: tenant/workspace.
- `Membership`: user<->organization role (`owner/admin/member/viewer`) and status.
- `Invitation`: pending/revoked/accepted tokenized invite.
- `Project`/`Task`: tenant-owned demo resources.
- `AuditEvent`: append-only event record.
- `ApiKey`: hashed tenant-scoped API credential.
- `Subscription`/`BillingEvent`/`UsageRecord`: billing and quota state.

## Tenancy
- Tenant resolution: authenticated user + active membership + session-selected org.
- `Current` holds request context.
- `TenantOwned` assigns/validates organization.
- Controllers use `policy_scope` and org relations.
- DB constraints include `organization_id` NOT NULL FKs and composite FK for `tasks(project_id, organization_id)` -> `projects(id, organization_id)`.

## Authorization
- Pundit `UserContext` (user, organization, membership).
- Tenant policies enforce active membership and role.
- Admin namespace requires `system_admin` and separate policies.

## Billing
- `Billing::Service` + adapters (`fake`, `stripe` boundary).
- Webhook endpoint verifies signature and records idempotent `BillingEvent`.

## Observability/ops (baseline)
- `/healthz` and `/readyz` endpoints.
- `scripts/` for verify/security/benchmark/release dry run.
- Docker Compose for Postgres; Dockerfile for production image.

## Limitations
- RLS not enabled by default (defense-in-depth gap).
- Some flows are baseline only and need full hardening/tests.
