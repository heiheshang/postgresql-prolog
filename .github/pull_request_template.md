## Summary

<!-- What changed and why (1–3 sentences). -->

## Test plan

- [ ] `make test` (or reason N/A)
- [ ] `make test-local-pg`
- [ ] `make test-local-pg-md5` / `make test-local-pg-scram` (auth or harness changes only)

## Row-decode performance (PERF-010–012)

<!-- Fill when you changed pg_protocol read/UTF-8 or pg_types decoder-list paths. See CONTRIBUTING.md. -->

- [ ] Not applicable (no changes to those paths)
- [ ] Ran focused benchmark and compared to `main`:

  ```bash
  PG_PROFILE_SCENARIOS="utf8_text,narrow_ints" \
  PG_PROFILE_ROWS="100000" \
  PG_PROFILE_PROFILE_ROWS="30000" \
  make profile-row-decode
  ```

  <!-- Paste scenario/path timings or note "within run noise, tests pass, byte-identical output". -->

- [ ] Confirmed: bulk `read_n_bytes/3`, `string_bytes` UTF-8 path, and per-column `Decoders` preserved (or justified with numbers)