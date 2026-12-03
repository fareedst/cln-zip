# Impact discovery — REQ-CLN_ZIP_TS_SPINE

**date:** 2026-12-03 · **request:** REQ-CLN_ZIP_TS_SPINE

## Active implementation spines

| Language | Status | Paths |
| --- | --- | --- |
| Ruby | active | `lib/cln_zip/`, `test/` |
| Go | active | `go/` |
| TypeScript | planned | `ts/` (greenfield) |

## tied_tokens_new (Wave A)

- `REQ-CLN_ZIP_TS_SPINE`
- `ARCH-CLN_ZIP_*_TS` (10 layout + `ARCH-CLN_ZIP_ZIP_IO_TS`)
- `IMPL-CLN_ZIP_*_TS` (12 with classifier/color/dry_run splits)

## tied_tokens_affected (backfill)

- All planned `ARCH/IMPL-*_GO` missing from project indexes (see go-wave-a-backfill-checklist.md)
- `semantic-tokens.yaml`, `REQ-CLN_ZIP_GO_SPINE` traceability (read-only status)

## Module boundaries touched

| Boundary | Ruby | Go | TypeScript |
| --- | --- | --- | --- |
| TIED project YAML | — | backfill | enroll |
| Product code | frozen | frozen | new |
| `scripts/` | — | — | `verify-spines.sh` |
| `docs/` | — | — | triple-spine docs |
| `testdata/` | shared | shared | shared Class C |

## async_in_scope

**true** — Node.js async I/O, Promise-based tests (`node:test`), flock/fs sequencing vs Ruby sync.

**async_matched_semantic_classes:** `await_sequencing`, `shared_data`, `termination`

## Adversarial depth (recorded)

- **depth_tier:** minimal (pre-RED) → integrated at verification
- **gate_policy:** advisory
- **assurance_profile:** baseline-functional
- **research_profile:** integrated-agent

## First-divergence hypotheses

1. TS ZIP library recompresses where Go `CreateRaw` succeeds.
2. TS flock ordering differs on hide-unchanged skip-lock path.
3. TS omits embedder `:zip_result` hook parity.