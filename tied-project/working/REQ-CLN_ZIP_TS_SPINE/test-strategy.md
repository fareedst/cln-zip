# Test strategy — REQ-CLN_ZIP_TS_SPINE (multi-language)

**depth_tier:** integrated (verification) · **gate_policy:** advisory

## Active implementation spines

| Language | ARCH (layout) | IMPL pattern | Harness command | Mode B test_path |
| --- | --- | --- | --- | --- |
| Ruby | `ARCH-CLN_ZIP_*` (brownfield) | `IMPL-CLN_ZIP_*` | `ruby -Ilib test/<file>` | `test/` |
| Go | `ARCH-CLN_ZIP_*_GO` | `IMPL-CLN_ZIP_*_GO` | `cd go && go test ./...` | `go/...` |
| TypeScript | `ARCH-CLN_ZIP_*_TS` | `IMPL-CLN_ZIP_*_TS` | `cd ts && npm test` | `ts/src/` |

## Parity classes

| Class | Scope | Notes |
| --- | --- | --- |
| A (mandatory) | All Ruby `test_*` methods in [Go spine manifest](../REQ-CLN_ZIP_GO_SPINE/test-strategy.md) (~55 + helpers named in manifest) | TS: `// metric: <suffix>` + `test('<suffix>', ...)`; Go witness required green before TS RED on same metric |
| B (optional) | CLI signal exits 130/143 | TS composition smoke like Go |
| C (fixtures) | `testdata/archives/` | Shared bytes for all three spines |

## Metric convention (TypeScript)

```typescript
// metric: parse_cli_requires_excludes
test('parse_cli_requires_excludes', async (t) => { ... });
```

Ruby `test_foo_bar` → Go `// metric: foo_bar` / `TestFooBar` → TS `// metric: foo_bar` / `test('foo_bar', ...)`.

## Manifest authority

Use the **Ruby test manifest** and **Go package mapping** in [`../REQ-CLN_ZIP_GO_SPINE/test-strategy.md`](../REQ-CLN_ZIP_GO_SPINE/test-strategy.md). For each row, add a **TS module** column during build slices:

| Go package (reference) | TS module (target) |
| --- | --- |
| `internal/clnzip/classify` | `ts/src/internal/classify` |
| `internal/clnzip/gitignore` | `ts/src/internal/gitignore` |
| `internal/clnzip/plan` | `ts/src/internal/plan` |
| `internal/clnzip/prune` | `ts/src/internal/prune` |
| `internal/clnzip/cli` | `ts/src/internal/cli` |
| `internal/clnzip/report` | `ts/src/internal/report` |
| `internal/clnzip/platform` | `ts/src/internal/platform` |
| `internal/clnzip/zipio` | `ts/src/internal/zipio` |
| `clnzip` | `ts/src/clnzip` |

Library alias test `top_level_aliases_match_cln_zip_namespace` → TS witness **`public_library_exports`** (same Class A intent as Go).

## Build slice → expected TS test growth

| Slice | New TS tests (minimum) |
| --- | --- |
| spine-classify-plan-ts | classifier + gitignore |
| spine-prune-replace-ts | exclude e2e + safe/unsafe + probe + Class C |
| spine-reporter-cli-ts | output + hide + multi-target + CLI |
| spine-library-api-ts | library + hooks |

## RED / GREEN

- **go-tied-wave-a-backfill:** no product RED; YAML/pseudo-code only.
- **TS slices:** TypeScript-only RED for new code; Ruby frozen; Go code frozen unless LEAP.

## Verification

```bash
scripts/verify-spines.sh
npx tsc -b ts/
```

Record `evidence/verification-evidence-manifest.v1.json` at verification phase.

## Class B (TS supplement)

| REQ | Behavior | TS witness |
| --- | --- | --- |
| `REQ-CLN_ZIP_CLI_CONTRACT` | Exit 2 on usage error | `// metric: cli_exit_usage` |
| `REQ-CLN_ZIP_CLI_CONTRACT` | Exit 130/143 on signals | document in IMPL CLI TS; optional metric if stable |