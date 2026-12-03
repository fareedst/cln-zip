# Impact discovery — REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B

**async_in_scope:** false (TIED/traceability migration only; no new AWAIT contracts)

## Modules touched

| Area | Change |
| --- | --- |
| `tied-project/requirements.yaml` + new REQ detail | enroll |
| `tied-project/{architecture,implementation}-decisions*` | rename + split |
| `tied-project/semantic-tokens.yaml` | new tokens |
| `lib/`, `test/` | token comments only |
| `go/`, `ts/` | `composed_with` + comments only |
| `docs/` | traceability mentions |

## IMPL inventory (rename scope)

| Brownfield IMPL | Pseudo-code sidecar | Go/TS composed_with |
| --- | --- | --- |
| `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY` | yes | TS only (add GO link optional in build) |
| `IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY` | yes | GO + TS |
| `IMPL-CLN_ZIP_COLOR_RUBY` | yes | GO + TS |
| `IMPL-CLN_ZIP_DRY_RUN_RUBY` | yes | GO + TS |
| `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY` | no | GO + TS |
| `IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY` | yes | GO + TS |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY` | no | GO + TS |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_RUBY` | no | GO + TS |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY` | no | GO + TS |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` | no | GO + TS |
| `IMPL-CLN_ZIP_REPORTER_RUBY` | yes | GO + TS |

**Out of scope:** `IMPL-CLN_ZIP_ZIP_IO_GO` / `_TS` keep `composed_with: IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` → retarget to `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY_RUBY` only.