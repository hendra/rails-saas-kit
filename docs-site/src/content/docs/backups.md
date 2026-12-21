---
title: Backups & Restore
---

## Database backup

```bash
docker compose exec -T db pg_dump -U rails_saas_kit rails_saas_kit_development > backup.sql
```

## Restore

```bash
cat backup.sql | docker compose exec -T db psql -U rails_saas_kit rails_saas_kit_development
```

## Storage

For local disk storage, back up `storage/`. For S3, use bucket versioning/backup policies.

## Verification

Restore into a disposable database and run `bin/rails db:migrate:status` and basic smoke checks.
