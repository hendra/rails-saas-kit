---
title: Quickstart
---

## Prerequisites

- Ruby (see `.ruby-version`)
- Bundler
- Docker with Compose
- PostgreSQL client tools

## Setup

```bash
cp .env.example .env
bin/setup
```

`bin/setup` installs gems, starts local Postgres via Docker Compose, prepares databases, and seeds demo data.

## Run the app

```bash
docker compose up -d db
bin/dev
```

Open `http://localhost:3000`.

## Demo credentials (development/test seed only)

- `owner@example.com` / `Password123!`
- `admin@example.com` / `Password123!`
- `member@example.com` / `Password123!`

## Stop

```bash
# stop Rails with Ctrl+C
# stop local DB:
docker compose down
```
