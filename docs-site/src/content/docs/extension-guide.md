---
title: Extension Guide
---

## Add a tenant-owned resource

1. Create table with `organization_id` and tenant-aware indexes.
2. Add model:

```ruby
class Widget < ApplicationRecord
  include TenantOwned
end
```

3. Add policy scope by `organization_id`.
4. In controllers, always use `policy_scope(Widget)`.
5. Add isolation tests (cross-tenant access must fail).
6. Add audit events for important actions.
