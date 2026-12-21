# ADR 0002: Use Solid Queue for background jobs

- Status: Accepted
- Date: 2026-12-21

## Context
The kit should avoid unnecessary infrastructure dependencies.

## Decision
Use Active Job with Solid Queue (DB-backed), configured as a separate queue database.

## Consequences
- No Redis required for jobs.
- Operational characteristics differ from Redis-backed queues; document tradeoffs.
