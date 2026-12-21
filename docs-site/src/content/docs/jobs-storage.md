---
title: Jobs & Storage
---

## Jobs

- Active Job uses Solid Queue (DB-backed).
- Queue DB is configured as a separate database in multi-db setup.
- Invitation mail is delivered via `deliver_later`.

## Storage

- Active Storage configured.
- Development/test use local disk.
- Production can be configured for S3-compatible service via env vars.

## Notifications

In-app notifications are stored in `notifications` table and scoped to organization + user.
