---
title: Troubleshooting
---

## DB connection errors

- Ensure DB is running: `docker compose up -d db`
- Check port mapping (`55432` by default)

## Tests fail due to pending migrations

```bash
RAILS_ENV=test bin/rails db:prepare
```

## Tenant context missing

Protected actions require an active organization. Create or switch organizations.

## TenantGuard DB audit errors

Run DB audit in Rails context (the provided script does this).
