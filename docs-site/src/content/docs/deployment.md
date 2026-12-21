---
title: Deployment
---

## Docker

```bash
docker build -t rails-saas-kit:verify .
docker compose up -d db
```

The production image runs as a non-root user and uses Thruster/Rails default container setup.

## Kamal

The app includes a generated Kamal config (`config/deploy.yml`). Review and adapt before any real deployment. Do not deploy without explicit maintainer authorization.

## Environment

See `.env.example` for required variables.
