---
title: TenantGuard
---

## Integration

TenantGuard is pinned from Git tag `v0.1.0-rc.2` (RubyGems package unavailable at integration time).

```bash
make tenantguard-audit
```

The audit runs:

- static audit (`tenantguard audit --path app --format text --fail-on high`)
- DB audit in Rails context (`tenantguard audit-db --fail-on high`)

## Config

See `config/initializers/tenantguard.rb`.

## Evidence

- `tmp/verify/tenantguard-audit.log`
- `tmp/verify/tenantguard-audit.json`
- `tmp/verify/tenantguard-db-audit.log`
