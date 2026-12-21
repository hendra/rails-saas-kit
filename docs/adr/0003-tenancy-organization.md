# ADR 0003: Organization as tenant boundary

- Status: Accepted
- Date: 2026-12-21

## Context
The product needs B2B multi-tenancy with users belonging to multiple organizations.

## Decision
Use `Organization` as the tenant. `Membership` joins global `User` to `Organization` with role/status. All tenant-owned records carry `organization_id` and are queried through tenant-scoped policies.

## Consequences
- Clear tenant boundary.
- Requires discipline in every query/controller/job.
