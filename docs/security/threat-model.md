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
