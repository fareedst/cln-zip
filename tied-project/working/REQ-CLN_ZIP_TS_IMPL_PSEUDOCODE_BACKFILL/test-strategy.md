# Test strategy — REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL

**depth_tier:** minimal (inquiry) · **gate_policy:** advisory  
**Change type:** TIED + pseudo-code + comment-only three-way (no new assertions required unless LEAP gap found)

## Active spine under change

| Language | What changes | Harness |
| --- | --- | --- |
| TypeScript | `IMPL-*_TS` sidecars; `essence_pseudocode_path`; test/prod **comments** | `cd ts && npm test` (via `scripts/verify-spines.sh`) |
| Ruby / Go | **Frozen** | Same harness |

## Verification layers

| Layer | Command / tool | Pass criterion |
| --- | --- | --- |
| Regression | `scripts/verify-spines.sh` | Exit 0 (tri-spine) |
| Pseudo-code B | `pseudocode_validate` per changed sidecar | No blocking errors |
| Pseudo-code C | `pseudocode_analyze` `gate_mode: true` | No blocking errors per IMPL |
| Three-way | Manual audit: manifest test files | Each Active block has literal block-lead in test (and prod when required) |
| TIED | `tied_validate_consistency`, `lint_yaml` on mutated project YAML | Project tokens consistent |
| REQ verify | `tied_verify` (if promotion) | S-TSPC criteria derived from evidence |

## Test files in three-way scope

Primary (from [traceability-path-repair.md](evidence/traceability-path-repair.md) after repair):

- `ts/src/internal/classify/classifier.test.ts`
- `ts/src/internal/gitignore/ruleset.test.ts`
- `ts/src/internal/plan/rewrite.test.ts`
- `ts/src/internal/cli/cli.test.ts`
- `ts/src/internal/prune/output_modes.test.ts`
- `ts/src/internal/prune/pruner.test.ts`
- `ts/src/internal/zipio/zipio.test.ts`
- `ts/src/clnzip/index.test.ts`

Secondary (cross-IMPL metrics): `gitignore_cli.test.ts`, `class_c.test.ts` — update block-leads only when pseudo-code blocks explicitly trace to them.

## Authoring references (build)

- Production loci: [evidence/production-path-matrix.md](evidence/production-path-matrix.md)
- ARCH / composed_with comments: [evidence/arch-token-guide.md](evidence/arch-token-guide.md)
- Async rows: [evidence/async-catalog-scope.md](evidence/async-catalog-scope.md)

## Mode B

**Not required** at minimal depth. Optional integrated inquiry on `ts/src/` post-close-out if sponsor raises tier.

## RED / GREEN policy

**No new RED product tests** in default scope. If pseudo-code authoring discovers missing FAILURE_MODES coverage, stop and record LEAP proposal before adding tests.