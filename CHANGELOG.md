# Changelog

## 0.1.0-rc.1 (unreleased)

- Initial Rails SaaS Kit foundation.
- Multi-tenant organization/membership model with tenant-scoped resources.
- Devise authentication with MFA (TOTP) and recovery codes.
- Pundit authorization and audit events.
- Billing adapter layer (fake + Stripe boundary) with signed/idempotent webhooks.
- API v1 with tenant-scoped API keys.
- Admin namespace.
- TenantGuard integration and isolation tests.
- Docker/Makefile/scripts/docs baseline.
- Hardening: invitation create seat-limit race locked transactionally; billing webhook stale out-of-order guard (timestamp-aware) with regression test.
