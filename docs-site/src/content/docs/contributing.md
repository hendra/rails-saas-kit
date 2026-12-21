---
title: Contributing & Upgrades
---

## Contributing

- Run `make lint test test-isolation security`
- Add tests for behavior and tenant isolation
- Do not weaken security gates

## Upgrades

- Review CHANGELOG and ADRs
- Run migrations in staging first
- Re-run `make verify` before release
