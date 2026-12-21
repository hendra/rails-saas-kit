# Threat Model (baseline)

## Assets
- User identities, sessions, MFA secrets/recovery codes.
- Tenant data (organizations, memberships, projects, tasks, notifications, audit logs).
- Billing state and webhook events.
- API keys.

## Trust boundaries
- Browser <-> Rails app.
- API client <-> Rails API.
- Billing provider webhook <-> webhook endpoint.
- App <-> PostgreSQL.
- Admin namespace <-> system-admin-only controls.

## Key risks and mitigations

| Risk | Mitigation | Status |
|---|---|---|
| Cross-tenant data access | `organization_id` FKs, composite FK (tasks->projects), policy scopes, controller scoping, isolation specs, TenantGuard audit | Partial |
| Auth bypass/session abuse | Devise, confirmation/lockable, MFA (TOTP), recovery-code hashing, request auth | Partial |
| Privilege escalation | Pundit policies, role checks, system-admin boundary | Partial |
| Webhook spoofing/replay | HMAC signature verification (fake), idempotent provider event id | Partial |
| Secrets leakage | `.env.example`, no secrets in repo, gitleaks/trivy in security script | Partial |
| Mass assignment | explicit strong params | Partial |
| CSRF/XSS | Rails defaults, CSP initializer | Partial |

## Known gaps
- RLS not enabled by default (defense-in-depth only; app-level scoping is primary).
- Rack::Attack is wired (login/password reset/API throttles) but uses in-process MemoryStore by default; distributed deployments need a shared cache store.
- Stripe adapter boundary exists but live Stripe checkout/portal/cancel flows are not verified (fake adapter is the verified deterministic path).
- Outbound webhook delivery is modeled (WebhookEndpoint/WebhookDelivery) but not implemented end-to-end.
- OAuth provider adapters are not configured (no live provider keys).
- No independent external security audit.
- Action Cable real-time delivery is not implemented; notifications/UI use HTTP flows.

## EX-003: Unfixed upstream base-image CVEs (container)

- Source: full unfiltered Trivy image report (`tmp/verify/trivy-image-full.log`, release artifact when published).
- Observed on local verify scan (2026-12-21, `rails-saas-kit:verify` built from `ruby:4.0.10-slim`): 113 HIGH/CRITICAL findings across 50 unique CVEs; 1 CRITICAL (`CVE-2026-6653`, libxml2, DoS, no fixed version in scanned Debian package). No fixable HIGH/CRITICAL remained under `--ignore-unfixed` gate.
- Affected packages (examples): util-linux/bsdutils/libmount, curl/libcurl, gnupg/dirmngr/gpg, dpkg, imagemagick, libexpat1, libxml2, libsqlite3, libtiff6, libopenexr, libx11, openssl-related base packages, perl, systemd libs (as present in base image).
- Runtime applicability assessment (RC context): Rails web app runs as non-root in container; no X11 runtime, no local shell exposure by design, no ImageMagick processing path relied on by app, PostgreSQL used (not SQLite) as primary DB; however base OS libraries remain present and some (e.g. libxml2 via XML parsing stacks, curl) may be reachable depending on workload. This is not proof of non-exploitability.
- Mitigation: production image pinned to patched Ruby 4.0.10-slim; non-root container; minimal exposed ports; no privileged mode; secrets not baked into image; actionable CVE gate fails CI on fixable HIGH/CRITICAL; full report preserved for triage.
- Residual risk: unfixed upstream OS/library CVEs remain until Debian/base-image packages publish fixes. Experimental prerelease only; not production-ready without independent security review.
- Owner: maintainer. Review by: 2026-12-28 (or sooner when base image updates are available).

## RLS decision (defense-in-depth)
- PostgreSQL Row-Level Security (RLS) is **not enabled** in the current schema/migrations.
- Current primary controls: application-level tenant scoping (`Current.organization` / `current_organization`), Pundit policies/policy scopes, explicit `organization_id` foreign keys and NOT NULL constraints, composite FK (`tasks.organization_id -> projects` via `[organization_id,id]`), model validation, and request/isolation specs.
- TenantGuard DB audit confirms 0 high/critical DB findings but reports LOW `TGDB010` (RLS not enabled) for tenant tables - this is expected given the decision.
- Decision: defer RLS enablement until a dedicated migration designs per-table policies, non-superuser app role, transaction-scoped `SET LOCAL` tenant context, and pool/reuse tests. Enabling RLS incorrectly can break the app or give false confidence.
- Evidence: `make tenantguard-audit` logs in `tmp/verify/` (when captured), `docs/progress.md`.

## Auth/session notes (continuation 7)
- Email change requires current password and Devise reconfirmable confirmation; original email remains active until confirmed.
- Session revocation rotates `sessions_invalidated_at` which is included in Devise `authenticatable_salt`, invalidating existing sessions/remember cookies; current session is re-signed in.
