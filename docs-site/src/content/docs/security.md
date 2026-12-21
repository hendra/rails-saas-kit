---
title: Security Limitations
---

## Known limitations (RC)

- RLS is not enabled by default (TenantGuard reports LOW defense-in-depth findings).
- Stripe adapter is a boundary implementation; live Stripe flows are not verified.
- Rate limiting is basic and depends on configured cache store semantics.
- No full outbound webhook delivery worker with SSRF allowlist is implemented in this RC.
- No impersonation feature (intentional).
- This RC has not undergone independent external security audit.

## Security controls present

- Tenant scoping and Pundit authorization
- Devise auth + MFA
- Signed/idempotent billing webhook handling
- Brakeman, bundler-audit, gitleaks, trivy in security script
