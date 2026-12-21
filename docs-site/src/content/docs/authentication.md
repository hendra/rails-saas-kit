---
title: Authentication & MFA
---

## Authentication

Devise provides:

- registration, login/logout
- email confirmation
- password reset
- account lockout
- remember-me and tracking

## MFA

TOTP MFA is implemented with `rotp`.

- User generates a secret from Account page.
- User confirms with authenticator code to enable MFA.
- Recovery codes are generated and stored as SHA-256 digests.
- Sign-in requires MFA challenge when enabled.

## Session security

- CSRF protection enabled by Rails.
- Session fixation prevented by Devise sign-in.
- MFA challenge uses a short-lived session marker (`mfa_user_id`).

## Limitations

- Email change reconfirmation uses Devise defaults; review for your production policy.
- OAuth provider adapters are not configured (no live provider keys).
