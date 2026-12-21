---
title: Generators
---

## Included generator

This RC includes a minimal tenant-scoped resource pattern in code (model + policy + controller + request specs). A dedicated Rails generator is planned.

## Manual recipe

1. Add migration with `organization_id` (NOT NULL, FK, index).
2. Add model with `include TenantOwned`.
3. Add Pundit policy with org scoping.
4. Add controller that uses `policy_scope` and `current_organization`.
5. Add request and isolation tests.
