# Traceability path repair (IMPL-*_TS)

TIED detail files use a mistaken `internal/clnzip/` segment and wrong library test filename. **Build slice `repair-ts-traceability-paths`** updates `traceability.tests` only (no behavior change).

| IMPL token | Current path (wrong) | Correct path on disk |
| --- | --- | --- |
| `IMPL-CLN_ZIP_ARGV_PRESCAN_TS` | `ts/src/cmd/clnzip/cli.test.ts` | `ts/src/internal/cli/cli.test.ts` |
| `IMPL-CLN_ZIP_COLOR_TS` | `ts/src/internal/clnzip/prune/output_modes.test.ts` | `ts/src/internal/prune/output_modes.test.ts` |
| `IMPL-CLN_ZIP_DRY_RUN_TS` | same | same |
| `IMPL-CLN_ZIP_REPORTER_TS` | same | same |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_TS` | `ts/src/internal/clnzip/prune/pruner.test.ts` | `ts/src/internal/prune/pruner.test.ts` |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_TS` | same | same |
| `IMPL-CLN_ZIP_ZIP_IO_TS` | `…/clnzip/prune/…`, `…/clnzip/zipio/…` | `ts/src/internal/prune/pruner.test.ts`, `ts/src/internal/zipio/zipio.test.ts` |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` | `ts/src/clnzip/clnzip.test.ts` | `ts/src/clnzip/index.test.ts` |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_TS` | same | same |
| `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS` | `ts/src/internal/clnzip/classify/...`, `.../plan/...` | `ts/src/internal/classify/classifier.test.ts`, `ts/src/internal/plan/rewrite.test.ts` |
| `IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS` | `…/clnzip/gitignore/…` if present | `ts/src/internal/gitignore/ruleset.test.ts` |
| `IMPL-CLN_ZIP_ARCHIVE_PROBE_TS` | `…/clnzip/plan/…` if present | `ts/src/internal/plan/rewrite.test.ts` |

Verify with: `find ts -name '*.test.ts'` before closing **`repair-ts-traceability-paths`**.