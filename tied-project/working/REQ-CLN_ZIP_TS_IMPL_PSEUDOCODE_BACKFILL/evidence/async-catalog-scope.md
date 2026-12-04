# Async catalog scope (`async_in_scope: true`)

Build slice **`gate-pseudocode`** must include closed async catalog rows for blocks that use `AWAIT`, `Promise`, `fs.promises`, subprocess spawn, or file locks.

| IMPL | Modules | Typical boundaries |
| --- | --- | --- |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_TS` | `platform/lock.ts`, `install.ts` | lock acquire/release; `cp -p` spawn |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_TS` | `prune/pruner.ts` | async prune pipeline; flock ordering |
| `IMPL-CLN_ZIP_ZIP_IO_TS` | `zipio/rawcopy.ts` | stream read/write AWAIT |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` | `clnzip/index.ts` | public async entrypoints |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_TS` | hooks + CLI run | event/async hook delivery |
| `IMPL-CLN_ZIP_REPORTER_TS` | `report/reporter.ts` | async write paths if present |

Classifier, gitignore, argv prescan, color, dry-run, archive probe: **sync-first** unless code shows `await` — add catalog row only when AWAIT appears in the production locus for that block.