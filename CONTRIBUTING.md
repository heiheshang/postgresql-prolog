# Contributing

Thank you for helping improve `postgresql-prolog`. This document complements the [README](README.md) testing section with review expectations and performance guardrails.

## Before you open a pull request

1. Run the integration suite against your PostgreSQL instance:

   ```bash
   make test
   ```

2. Run the disposable local PostgreSQL suite (required for driver changes):

   ```bash
   make test-local-pg
   ```

3. If you change authentication, the test harness, or session recovery, also run:

   ```bash
   make test-local-pg-md5
   make test-local-pg-scram
   ```

4. Keep the [module split](README.md#️-architecture): orchestration in `pg.pl`, wire codec in `pg_protocol.pl`, types in `pg_types.pl`, session state in `pg_session.pl`.

## Row-decode performance guardrails (PERF-010–012)

Some paths are **verified baselines**. Regressing them has been measured to hurt large result sets materially. Treat the items below as merge gates, not optional profiling.

### When this section applies

Require the benchmark workflow if your change touches any of:

| Area | Files / topics |
|------|----------------|
| Protocol read and framing | `pg_protocol.pl` — `read_message/2`, `read_n_bytes/3`, `parse_data_row/2`, message length handling |
| UTF-8 and text bytes | `pg_protocol.pl` — `bytes_text/2`, `codes_bytes/2`, `text_bytes/2` |
| Row assembly and decoders | `pg_types.pl` — `extract_data/3`, `extract_data_rows/4`, `decode_field/3`, `columns_decoders/2`, `resolve_decoder/2`, `decode_value/3` |
| Shared result path | `pg_query_result.pl` — only if classification changes which messages are passed to `extract_data/3` |

Orchestration-only edits in `pg.pl` / `pg_prepared.pl` that do not alter the decode pipeline do not require a profile run unless reviewers ask for one.

### Do not regress (without proof)

- **Bulk socket reads** — keep `read_n_bytes/3` on `read_string/3`; do not revert to per-byte `get_byte/2` for payload reads.
- **UTF-8 conversion** — keep hot-path `string_bytes(..., utf8)` in `bytes_text/2` / `codes_bytes/2`; do not reintroduce list-walking UTF-8 DCGs on the decode path.
- **Per-column decoders** — resolve each column’s decoder once per result set (`columns_decoders/2` + threaded `Decoders`); do not call full `type_decoder/3` dispatch on every field in the row loop.
- **Offset-based string slicing** on large payloads was measured and rejected (~900× slower); use forward list traversal only.

### Required checks

1. Correctness (always):

   ```bash
   make test-local-pg
   ```

2. Focused row-decode benchmark (when the table above applies):

   ```bash
   PG_PROFILE_SCENARIOS="utf8_text,narrow_ints" \
   PG_PROFILE_ROWS="100000" \
   PG_PROFILE_PROFILE_ROWS="30000" \
   make profile-row-decode
   ```

   - Compare wall or CPU time for the same scenario/path/row count against `main` before your change (or note “no regression” in the PR if noise is high).
   - Decoded terms must remain identical to the prior behavior; use tests, not eyeballing profiler output alone.
   - Do **not** run `make profile-row-decode` and `make test-local-pg` in parallel — they share the same `.test-pg` instance.

Optional wider sweep before a release or large refactor:

```bash
PG_PROFILE_SCENARIOS="utf8_text,narrow_ints,wide_text" \
PG_PROFILE_ROWS="100000,300000" \
make profile-row-decode
```

Historical baselines and optimization notes live in the maintainer skill tree under `.cursor/skills/pg-row-decode-benchmarking/reference.md` when present in your checkout; the Makefile target and `bench/pg_row_profile.pl` are the canonical runnable harness in the repository.

## Pull requests

Use the [pull request template](.github/pull_request_template.md) checklist. Describe behavior impact, tests run, and benchmark results when the performance section applies.

## Questions

Open a [GitHub issue](https://github.com/heiheshang/postgresql-prolog/issues) for design discussion before large API or protocol changes.