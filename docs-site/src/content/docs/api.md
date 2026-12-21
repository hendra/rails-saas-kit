---
title: API
---

## Versioning

Base path: `/api/v1`

## Authentication

Use an organization API key:

```bash
curl -H "Authorization: Bearer rsk_..." http://localhost:3000/api/v1/me
```

## Endpoints

- `GET /api/v1/me`
- `GET/POST /api/v1/projects`
- `GET/PATCH/DELETE /api/v1/projects/:id`
- `GET/POST /api/v1/projects/:project_id/tasks`
- `GET/PATCH/DELETE /api/v1/projects/:project_id/tasks/:id`

## Idempotency

`POST /api/v1/projects` supports `Idempotency-Key` header (scoped to organization).
