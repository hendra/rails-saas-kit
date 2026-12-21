---
title: Architecture
---

## Overview

Rails SaaS Kit is a Rails modular monolith.

- Web/UI: Rails controllers + Hotwire + Tailwind
- Auth: Devise
- Authorization: Pundit policies
- Tenancy: Organization is the tenant; Membership joins users to organizations
- Billing: adapter interface (`fake` default, `stripe` boundary)
- Jobs: Active Job with Solid Queue
- DB: PostgreSQL

## Key models

- `User` - global identity
- `Organization` - tenant
- `Membership` - role + status per user/org
- `Project` / `Task` - tenant-owned demo resources
- `AuditEvent` - append-only activity record
- `ApiKey` - tenant-scoped API credentials

## Request context

`Current` stores request-scoped attributes (user, organization, membership, request id). Tenant resolution comes from authenticated membership and session-selected organization.
