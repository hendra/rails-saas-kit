---
title: Billing & Quotas
---

## Billing

Billing uses an adapter interface:

- `fake` (default): local deterministic adapter, no external calls
- `stripe`: boundary adapter; requires explicit configuration and is not fully wired for live checkout in this RC

Plans are defined in `PlanCatalog` (Free/Pro/Business).

## Webhooks

`POST /webhooks/billing/:provider` verifies signatures (HMAC for fake adapter) and is idempotent by provider event id.

## Quotas

- Project creation checks org project limit under row lock.
- Seat count includes active members + pending invitations.
- API rate limit is a simple per-org/IP counter (documented limitation: single-process semantics depend on cache store).

## Limitations

- Stripe live flows are not verified.
- Usage metering is minimal.
