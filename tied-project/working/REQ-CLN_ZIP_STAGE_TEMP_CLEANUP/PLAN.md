# PLAN: REQ-CLN_ZIP_STAGE_TEMP_CLEANUP

plan_phase: close-out-complete  
**REQ token:** `REQ-CLN_ZIP_STAGE_TEMP_CLEANUP`  
**Working root:** `tied-project/working/REQ-CLN_ZIP_STAGE_TEMP_CLEANUP/`  
**Linked Cursor plan:** `.cursor/plans/stage_temp_gc_fix_d2ace43e.plan.md`

## Request (one sentence)

Fix the TypeScript pruner so mutating in-place rewrites **always** remove co-located `.archive.*` staging directories (success or failure), matching Ruby/Go hygiene under [REQ-CLN_ZIP_SAFE_REPLACE](../../requirements/REQ-CLN_ZIP_SAFE_REPLACE.yaml).

## Context

TypeScript `ZipTreePruner#pruneFile` uses `mkdtemp(..., ".archive.")` beside each archive, writes `stage.zip` inside, then historically ran `finally { unlink(stagePath) }` only. Empty directories (for example under `~/.bkpdir/proximus/.archive.73WKiZ`) accumulate after every TS prune. Ruby uses `Tempfile.create` (auto-removed). Go uses `os.CreateTemp` on a **file** with `defer os.Remove`.

## Refine summary (confirmed)

| Topic | Decision |
| --- | --- |
| Spine scope | **TypeScript only** for product code |
| Staging shape | Keep `mkdtemp` dir + inner `stage.zip` (minimal diff) |
| Cleanup | `finally`: `unlink(stagePath)` then `rm(stageDir, { recursive: true, force: true })` |
| TIED | New REQ + wire `IMPL-CLN_ZIP_PRUNER_PIPELINE_TS` |
| TDD reconcile | **Keep debug draft** on disk; build-plan adds S-02, enrolls REQ, LEAP-notes order |
| Depth | `minimal` · `gate_policy: advisory` |
| Jev / plan-process / CSR adjuncts | **Skipped** (single-module bugfix) |

## Refinements (refine-plan pass 1)

1. **S-02 failure path (concrete):** In `pruner.test.ts`, use `node:test` `mock.module` on [`ts/src/internal/zipio/signature.js`](../../../ts/src/internal/zipio/signature.js) so `validateRewrittenArchive` rejects once; call `pruneFiles`; assert `readdir(parent)` has no `.archive.*` and archive bytes unchanged (`fileSize` or entry list vs fixture).
2. **S-01:** Rename/link test `metric_stage_temp_dir_removed_after_prune` to **SC-STAGE-01** in IMPL sidecar comments (already drafted on disk).
3. **SC-STAGE-03:** Satisfied by S-02 byte/entry equality assertion; no separate test unless cheap.
4. **IMPL pseudo-code:** `PRUNE_FILE_REPLACE` EFFECTS/`finally` must state unlink + `rm(stageDir)`; run `pseudocode_validate` in build-plan.
5. **Vocab (build-plan RECORD):** One sentence in [`tied-project/vocab/library-api.md`](../../vocab/library-api.md) — co-located **staging directory** (`.archive.*`) removed after rewrite.

## Refinements (refine-plan pass 2)

6. **No Ruby/Go code** — optional build grep: `rg 'mkdtemp.*\\.archive'` must hit only TS pruner.
7. **`scripts/verify-spines.sh`:** Regression harness only; no new spine tests required.
8. **Operator cleanup** of pre-existing empty dirs remains **non-goal** (`find … -name '.archive.*' -empty -delete`).
9. **Draft code** in [`ts/src/internal/prune/pruner.ts`](../../../ts/src/internal/prune/pruner.ts) and test S-01 are **provisional** until REQ enrollment + `tied_validate_consistency` + full TS suite in build-plan.

## Architecture

```mermaid
flowchart TD
  lock[withExclusiveLock]
  mkdtemp[mkdtemp .archive.dir]
  stage[rawCopy validate install]
  finallyBlock[finally unlink stage.zip rm stageDir]
  lock --> mkdtemp --> stage --> finallyBlock
  stage -->|error| finallyBlock
```

Tokens: **`ARCH-CLN_ZIP_PRUNER_PIPELINE_TS`** (unchanged), **`IMPL-CLN_ZIP_PRUNER_PIPELINE_TS`** (pseudo + traceability), new **`REQ-CLN_ZIP_STAGE_TEMP_CLEANUP`**.

## Satisfaction criteria

| ID | Criterion |
| --- | --- |
| SC-STAGE-01 | After successful mutating prune, parent directory has zero names matching `^\.archive\.` |
| SC-STAGE-02 | After rewrite failure inside the lock, parent still has zero `.archive.*` |
| SC-STAGE-03 | On rewrite failure, source archive content unchanged (same as SAFE_REPLACE) |

## Build-plan steps

1. **TIED records** — `feature_create` / enroll REQ, update `semantic-tokens.yaml`, IMPL detail links REQ + test metrics.
2. **IMPL pseudo-code** — finalize `PRUNE_FILE_REPLACE` finally clause; `pseudocode_validate`.
3. **RED / GREEN tests** — S-01 (exists), S-02 (`mock.module`); darwin-gated.
4. **Code** — confirm `pruner.ts` finally block; no Go/Ruby edits.
5. **Verify** — `cd ts && npm test`, `npx tsc -b`, `tied_validate_consistency`, `tied_verify` with new REQ when wired.
6. **CITDP** — persist `tied-project/citdp/CITDP-REQ-CLN_ZIP_STAGE_TEMP_CLEANUP.yaml` after implementation per policy.

## Adversarial inquiry

| Field | Value |
| --- | --- |
| `depth_tier` | `minimal` |
| `gate_policy` | `advisory` |
| N/A rationale | See [`evidence/not-applicable-adversarial-pre-implementation.md`](evidence/not-applicable-adversarial-pre-implementation.md) |

## Documented defaults

| decision | default_chosen | rationale | alternate_path | psi_label | reversibility |
| --- | --- | --- | --- | --- | --- |
| Staging shape | dir + `stage.zip` | Minimal TS diff | Go-style single temp file | hygiene | reversible |
| Cleanup API | `rm(..., { recursive, force })` | Tolerates partial unlink | `rmdir` only | hygiene | reversible |
| TDD entry | Keep debug draft | Suite already green for S-01 | Revert + strict RED | process | reversible |
| S-02 technique | `mock.module` on zipio | No new test hooks in production | Export test-only seam | test | reversible |

## Non-goals

- Bulk cleanup of historical `.archive.*` on disk
- Moving staging to `$TMPDIR`
- New CLI or library API surface

## Test strategy

See [`test-strategy.md`](test-strategy.md).

## Handoff

**`plan_phase: pre-implementation`**

**Do next:** `@build-plan` on this working folder.