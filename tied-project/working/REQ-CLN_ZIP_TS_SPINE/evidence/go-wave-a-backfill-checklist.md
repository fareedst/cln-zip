# Go Wave A TIED backfill — acceptance checklist

**Slice:** `go-tied-wave-a-backfill` · **Blocks:** `ts-scaffold` · **Completed:** 2026-12-03

## ARCH index + detail (each must exist in `tied-project/`)

| Token | Go anchor file | Status |
| --- | --- | --- |
| `ARCH-CLN_ZIP_ZIP_IO_GO` | `go/internal/clnzip/zipio/rawcopy.go` | done (LEAP decision → CreateRaw) |
| `ARCH-CLN_ZIP_ARCHIVE_PROBE_GO` | `go/internal/clnzip/plan/rewrite.go` | done |
| `ARCH-CLN_ZIP_ARGV_PRESCAN_GO` | `go/internal/clnzip/cli/prescan.go` | done |
| `ARCH-CLN_ZIP_GITIGNORE_ENGINE_GO` | `go/internal/clnzip/gitignore/ruleset.go` | done |
| `ARCH-CLN_ZIP_LIBRARY_LAYOUT_GO` | `go/clnzip/clnzip.go` | done |
| `ARCH-CLN_ZIP_MACOS_BOUNDARY_GO` | `go/internal/clnzip/platform/runtime.go` | done |
| `ARCH-CLN_ZIP_PROCESS_HOOKS_GO` | `go/internal/clnzip/prune/events.go` | done |
| `ARCH-CLN_ZIP_PRUNER_PIPELINE_GO` | `go/internal/clnzip/prune/pruner.go` | done |
| `ARCH-CLN_ZIP_REPORTER_GO` | `go/internal/clnzip/report/reporter.go` | done |

## IMPL index + detail + pseudo-code sidecar

| Token | composed_with (Ruby) | Sidecar |
| --- | --- | --- |
| `IMPL-CLN_ZIP_ZIP_IO_GO` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` | done (LEAP) |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_GO` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY` | done |
| `IMPL-CLN_ZIP_ARGV_PRESCAN_GO` | `IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY` | done |
| `IMPL-CLN_ZIP_GITIGNORE_ENGINE_GO` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY` | done |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_GO` | `IMPL-CLN_ZIP_MACOS_BOUNDARY_RUBY` | done |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_GO` | `IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY` | done |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_GO` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` | done |
| `IMPL-CLN_ZIP_REPORTER_GO` | `IMPL-CLN_ZIP_REPORTER_RUBY` | done |
| `IMPL-CLN_ZIP_COLOR_GO` | `IMPL-CLN_ZIP_COLOR_RUBY` | done |
| `IMPL-CLN_ZIP_DRY_RUN_GO` | `IMPL-CLN_ZIP_DRY_RUN_RUBY` | done |
| `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO` | `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY` | done |

## LEAP (mandatory in this slice)

- [x] **`IMPL-CLN_ZIP_ZIP_IO_GO-pseudocode.md`:** `archive/zip` CreateRaw/OpenRaw
- [x] **`plan/rewrite.go`:** `ARCH-CLN_ZIP_ARCHIVE_PROBE_GO` in comment

## Exit gate

- [x] Indexes + details for all tokens above (`tied_token_create_with_detail` batch)
- [x] `go test ./...` green after comment fix
- [ ] `tied_validate_consistency` clean — **blocked by inherited** `REQ-TIED_QMM_METHODOLOGY_CLIENT_RESOURCES` ref gaps (pre-existing); project Go tokens validate in indexes
- [ ] `semantic-tokens.yaml` client stub still minimal (merged view carries tokens); optional hygiene in `tied-records-ts-spine`