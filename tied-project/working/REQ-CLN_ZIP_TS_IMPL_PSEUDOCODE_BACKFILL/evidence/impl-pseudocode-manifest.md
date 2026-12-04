# IMPL-*_TS pseudo-code manifest

**Request:** `REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL`

Authoritative enrollment list (12). Sidecar path: `tied-project/implementation-decisions/IMPL-CLN_ZIP_<NAME>_TS-pseudocode.md`.

| IMPL token | Sidecar status | Primary production | Ruby pseudo ref | Tests (TIED YAML → **disk truth**) |
| --- | --- | --- | --- | --- |
| `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS` | **done** | `ts/src/internal/classify/`, `plan/rewrite.ts` | — | YAML: `internal/clnzip/...` → **`ts/src/internal/classify/classifier.test.ts`**, **`ts/src/internal/plan/rewrite.test.ts`** |
| `IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS` | **missing** | `ts/src/internal/gitignore/` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY-pseudocode.md` | `ts/src/internal/gitignore/ruleset.test.ts` |
| `IMPL-CLN_ZIP_ARCHIVE_PROBE_TS` | **missing** | hide/unchanged probe in plan/prune | `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY-pseudocode.md` | `ts/src/internal/plan/rewrite.test.ts` |
| `IMPL-CLN_ZIP_ARGV_PRESCAN_TS` | **missing** | `ts/src/internal/cli/` prescan | `IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY-pseudocode.md` | YAML: `ts/src/cmd/clnzip/cli.test.ts` → **`ts/src/internal/cli/cli.test.ts`** |
| `IMPL-CLN_ZIP_COLOR_TS` | **missing** | reporter color | `IMPL-CLN_ZIP_COLOR_RUBY-pseudocode.md` | YAML: `…/internal/clnzip/prune/output_modes.test.ts` → **`ts/src/internal/prune/output_modes.test.ts`** |
| `IMPL-CLN_ZIP_DRY_RUN_TS` | **missing** | dry-run branch | `IMPL-CLN_ZIP_DRY_RUN_RUBY-pseudocode.md` | **repair** as color |
| `IMPL-CLN_ZIP_REPORTER_TS` | **missing** | `ts/src/internal/report/` | `IMPL-CLN_ZIP_REPORTER_RUBY-pseudocode.md` | **repair** as color |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_TS` | **missing** | lock/copy boundary | — | YAML: `…/clnzip/prune/pruner.test.ts` → **`ts/src/internal/prune/pruner.test.ts`** |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_TS` | **missing** | `ts/src/internal/prune/` | — | **repair** pruner test path |
| `IMPL-CLN_ZIP_ZIP_IO_TS` | **exists** | `ts/src/internal/zipio/` | — | `pruner.test.ts`, `zipio.test.ts` (repair `clnzip` segment) |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` | **missing** | `ts/src/clnzip/index.ts` | — | YAML: `clnzip.test.ts` → **`ts/src/clnzip/index.test.ts`** |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_TS` | **missing** | hooks in library | — | YAML: `clnzip.test.ts` → **`ts/src/clnzip/index.test.ts`** |

**Additional test files** (three-way / metrics, not always in single IMPL row): `ts/src/internal/cli/gitignore_cli.test.ts`, `ts/src/internal/fixtures/class_c.test.ts`, `ts/scaffold.test.ts` — cite in pseudo-code traceability only when blocks map to those modules.