# Production path matrix (TS spine on disk)

Use these paths in LEAP pseudo-code and three-way audits (not legacy `internal/clnzip/` segments in TIED).

| IMPL token | Production roots (authoritative) |
| --- | --- |
| `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS` | `ts/src/internal/classify/classifier.ts`, `exclude.ts`, `ts/src/internal/plan/rewrite.ts` |
| `IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS` | `ts/src/internal/gitignore/ruleset.ts`, `load.ts`, `wildmatch.ts` |
| `IMPL-CLN_ZIP_ARCHIVE_PROBE_TS` | `ts/src/internal/plan/rewrite.ts` (probe), prune integration as cited in Ruby witness |
| `IMPL-CLN_ZIP_ARGV_PRESCAN_TS` | `ts/src/internal/cli/prescan.ts`, `parse.ts`, `run.ts` |
| `IMPL-CLN_ZIP_COLOR_TS` | `ts/src/internal/report/color.ts`, `palette.ts` |
| `IMPL-CLN_ZIP_DRY_RUN_TS` | `ts/src/internal/prune/pruner.ts`, `events.ts` (dry-run branch) |
| `IMPL-CLN_ZIP_REPORTER_TS` | `ts/src/internal/report/reporter.ts`, `silent.ts` |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_TS` | `ts/src/internal/platform/lock.ts`, `install.ts`, `runtime.ts` |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_TS` | `ts/src/internal/prune/pruner.ts`, `events.ts`, `errors/prune.ts` |
| `IMPL-CLN_ZIP_ZIP_IO_TS` | `ts/src/internal/zipio/rawcopy.ts`, `ziputil.ts`, `signature.ts` |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` | `ts/src/clnzip/index.ts` |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_TS` | `ts/src/clnzip/index.ts` (hooks surface), `ts/src/internal/cli/run.ts` if hook dispatch cited |

**Note:** Package directory is **`report/`**, not `reporter/`.