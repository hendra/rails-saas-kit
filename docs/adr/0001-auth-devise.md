# ADR 0001: Use Devise for authentication

- Status: Accepted
- Date: 2026-12-21

## Context
The kit needs secure authentication (signup, confirmation, reset, lockout, trackable sessions) with low implementation risk.

## Decision
Use Devise with confirmable/lockable/trackable/registerable modules. Add custom TOTP MFA and recovery codes.

## Consequences
- Faster, well-understood baseline.
- Need to keep Devise + Hotwire integration and security settings reviewed.
