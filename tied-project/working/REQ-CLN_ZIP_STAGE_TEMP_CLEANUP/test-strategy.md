# Test strategy: REQ-CLN_ZIP_STAGE_TEMP_CLEANUP

Tests live in **`ts/src/internal/prune/pruner.test.ts`** (darwin-gated like existing prune metrics). RED before treating implementation complete unless sponsor accepts LEAP from debug draft (see PLAN § TDD reconcile). Tag test comments with **SC-STAGE-NN** / IMPL tokens.

| Criterion | Test name (metric) | Notes |
| --- | --- | --- |
| SC-STAGE-01 | `metric_stage_temp_dir_removed_after_prune` | Fixture ZIP with removable dir; after successful `pruneFiles`, `readdir(dirname(zip))` has no `name.startsWith(".archive.")` |
| SC-STAGE-02 | `metric_stage_temp_dir_removed_after_validate_failure` | `stage.test.ts`: `withCoLocatedArchiveStage` callback throws after touching `stage.zip`; parent still has zero `.archive.*` (tsx has no `mock.module`) |
| SC-STAGE-03 | (bound by S-02) | Archive bytes/entries unchanged when validate fails |
| Regression | existing `pruner.test.ts` metrics + `npm test` | No behavior change except staging GC |
| S-04 grep gate | manual in build-plan | `rg 'mkdtemp.*\\.archive' ts/` → pruner only |

**Proof boundary:** temp ZIPs under `os.tmpdir()` via `writeTestZip`; no sponsor home paths in repo tests.

**Suite order after GREEN:**

```text
cd ts && npm test
cd ts && npx tsc -b
```

Optional: `./scripts/verify-spines.sh` (harness regression; no new spine-specific assertions).