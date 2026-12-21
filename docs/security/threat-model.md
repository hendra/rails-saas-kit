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
- RLS not enabled by default.
- Rate limiting not fully wired with Rack::Attack.
- Stripe live flow not verified.
- No full outbound webhook delivery pipeline.
- No independent security audit.
- System/browser E2E coverage is minimal.

## RLS decision (defense-in-depth)
- PostgreSQL Row-Level Security (RLS) is **not enabled** in the current schema/migrations.
- Current primary controls: application-level tenant scoping (`Current.organization` / `current_organization`), Pundit policies/policy scopes, explicit `organization_id` foreign keys and NOT NULL constraints, composite FK (`tasks.organization_id -> projects` via `[organization_id,id]`), model validation, and request/isolation specs.
- TenantGuard DB audit confirms 0 high/critical DB findings but reports LOW `TGDB010` (RLS not enabled) for tenant tables - this is expected given the decision.
- Decision: defer RLS enablement until a dedicated migration designs per-table policies, non-superuser app role, transaction-scoped `SET LOCAL` tenant context, and pool/reuse tests. Enabling RLS incorrectly can break the app or give false confidence.
- Evidence: `make tenantguard-audit` logs in `tmp/verify/` (when captured), `docs/progress.md`.

## Auth/session notes (continuation 7)
- Email change requires current password and Devise reconfirmable confirmation; original email remains active until confirmed.
- Session revocation rotates `sessions_invalidated_at` which is included in Devise `authenticatable_salt`, invalidating existing sessions/remember cookies; current session is re-signed in.
