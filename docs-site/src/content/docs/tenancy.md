---
title: Tenancy & Authorization
---

## Tenant model

- Tenant: `Organization`
- Users are global; memberships grant access to orgs.
- A user may belong to multiple organizations.
- Active organization is stored in session but validated against active membership.

## Isolation rules

- Tenant-owned tables include `organization_id` (NOT NULL, indexed FK).
- Controllers scope queries through `policy_scope` / tenant relations.
- `TenantOwned` concern assigns/validates tenant context.
- Cross-tenant IDs return not found / forbidden.

## Authorization

- Pundit policies enforce role checks.
- Roles: owner, admin, member, viewer.
- Every protected action must authorize.
- System admin is a separate flag (`users.system_admin`) and separate `/admin` namespace.

## Known limitations

- RLS is not enabled by default in this RC; TenantGuard DB audit reports this as defense-in-depth gap.
- No impersonation feature.
