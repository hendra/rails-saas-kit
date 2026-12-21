# Rails SaaS Kit

A secure, extensible multi-tenant SaaS foundation for Ruby on Rails.

> Status: `v0.1.0-rc.1` (experimental prerelease). Not production-ready without independent security review and environment-specific hardening.

## What this is

Rails SaaS Kit is an open-source starter for B2B SaaS apps. It provides the boring-but-critical baseline: tenant isolation, authentication, roles, billing boundaries, audit logs, API keys, and verification scripts.

## Stack

- Ruby 4.0.8 / Rails 8.1.4.1
- PostgreSQL
- Hotwire (Turbo/Stimulus) + Tailwind CSS
- Devise (auth) + Pundit (authorization)
- Solid Queue / Solid Cache / Solid Cable
- RSpec

## Core features (current foundation)

- Organization-based multi-tenancy (users can belong to multiple orgs)
- Tenant-scoped projects/tasks with DB constraints and policy scoping
- Devise auth (confirmation, reset, lockout, trackable) + TOTP MFA + recovery codes
- Roles: owner/admin/member/viewer
- Billing adapter pattern (`fake` default, Stripe boundary) with signed/idempotent webhooks
- Tenant-scoped API keys + API v1 endpoints
- Audit events (append-only model)
- Admin namespace (system-admin-only)
- TenantGuard integration (pinned git tag)

## Quickstart

```bash
cp .env.example .env
bin/setup
bin/dev
```

Open http://localhost:3000

Demo users (dev/test seed only):
- `owner@example.com` / `Password123!`
- `admin@example.com` / `Password123!`
- `member@example.com` / `Password123!`

## Docker

```bash
docker compose up -d db
bin/setup
```

Production image build:

```bash
make docker-build
```

## Verification

```bash
make lint
make test
make test-integration
make test-isolation
make test-e2e
make tenantguard-audit
make security
make verify
```

See `docs/release-readiness-report.md` for current evidence and gaps.

## Documentation

- [Implementation plan](docs/implementation-plan.md)
- [Progress](docs/progress.md)
- [Architecture](docs/architecture.md)
- [Threat model](docs/security/threat-model.md)
- [Release readiness](docs/release-readiness-report.md)
- [Astro Starlight docs site](docs-site/)

## Security

This is an RC baseline. Known limitations are documented in `docs/security/threat-model.md` and `docs/release-readiness-report.md`.

Report vulnerabilities privately (see [SECURITY.md](SECURITY.md)).

## License

Apache-2.0. See [LICENSE](LICENSE).
