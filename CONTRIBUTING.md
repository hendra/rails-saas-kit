# Contributing

## Development setup

```bash
cp .env.example .env
bin/setup
bin/dev
```

## Checks

```bash
make lint
make test
make test-integration
make test-isolation
make test-e2e
make security
make verify
```

## Guidelines
- Keep tenant isolation explicit (org-scoped queries + Pundit policies).
- Add/adjust tests for behavior and isolation.
- Do not weaken security gates.
- Do not commit secrets.
