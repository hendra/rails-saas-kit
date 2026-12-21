# AGENTS.md

## Project
Rails SaaS Kit (`hendra/rails-saas-kit`) - secure, extensible multi-tenant SaaS starter for Ruby on Rails.

## Working rules
- Work on branch `work/release-readiness` unless instructed otherwise.
- Do not merge, tag, publish, deploy, or weaken security gates without explicit maintainer authorization.
- Never commit secrets. Use `.env.example` for configuration.
- Keep changes tenant-safe: all tenant-owned queries must be org-scoped and authorized.
- Prefer `make` targets and `bin/setup` for reproducible commands.

## Key commands
- Setup: `bin/setup` or `make setup`
- Lint: `make lint`
- Tests: `make test` / `make test-integration` / `make test-isolation` / `make test-e2e`
- Security: `make security`
- TenantGuard: `make tenantguard-audit`
- Full gate: `make verify`

## Evidence
- Progress: `docs/progress.md`
- Release status: `docs/release-status.json`
- Readiness report: `docs/release-readiness-report.md`
