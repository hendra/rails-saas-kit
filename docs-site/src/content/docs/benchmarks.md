---
title: Benchmarks
---

Run:

```bash
make benchmark
```

Output is written to `tmp/verify/benchmark.json`.

The benchmark is a small local smoke check (not a production capacity claim). It reports p50/p95/p99 latency for scoped project list, CRUD, and API-style payload mapping.
