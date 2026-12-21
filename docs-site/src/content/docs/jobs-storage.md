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
Delivery is handled by `DeliverNotificationJob` (tenant context propagated). The UI uses normal HTTP page loads/polling; Action Cable real-time delivery is not implemented in this RC.

## Outbound webhooks

Outbound webhook endpoint/delivery models exist as schema scaffolding, but end-to-end outbound webhook delivery (signing, retries, delivery worker) is **not implemented** in v0.1.0-rc.1. Inbound billing webhooks are supported (see Billing).
