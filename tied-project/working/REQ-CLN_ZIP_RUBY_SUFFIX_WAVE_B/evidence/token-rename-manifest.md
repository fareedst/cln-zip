# Token rename manifest — Wave B (atomic)

**Authority:** [PLAN.md](../PLAN.md) · generated refine-plan 2026-12-03

## IMPL — rename (11)

| From | To |
| --- | --- |
| `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY` | `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY_RUBY` |
| `IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY` | `IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY_RUBY` |
| `IMPL-CLN_ZIP_COLOR_RUBY` | `IMPL-CLN_ZIP_COLOR_RUBY_RUBY` |
| `IMPL-CLN_ZIP_DRY_RUN_RUBY` | `IMPL-CLN_ZIP_DRY_RUN_RUBY_RUBY` |
| `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY` | `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY_RUBY` |
| `IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY_RUBY` |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY_RUBY` |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_RUBY` | `IMPL-CLN_ZIP_MACOS_BOUNDARY_RUBY_RUBY` |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY` | `IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY_RUBY` |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY_RUBY` |
| `IMPL-CLN_ZIP_REPORTER_RUBY` | `IMPL-CLN_ZIP_REPORTER_RUBY_RUBY` |

## ARCH — disposition (8)

| Token | Action |
| --- | --- |
| `ARCH-CLN_ZIP_LIBRARY_LAYOUT` | **Split** — behavioral contract + **new** `ARCH-CLN_ZIP_LIBRARY_LAYOUT_RUBY` (Ruby `lib/cln_zip` load order) |
| `ARCH-CLN_ZIP_ARCHIVE_PROBE` | **Retain** behavioral — retarget traceability to `IMPL-*_RUBY` |
| `ARCH-CLN_ZIP_ARGV_PRESCAN` | **Retain** behavioral |
| `ARCH-CLN_ZIP_GITIGNORE_ENGINE` | **Retain** behavioral |
| `ARCH-CLN_ZIP_MACOS_BOUNDARY` | **Retain** behavioral |
| `ARCH-CLN_ZIP_PROCESS_HOOKS` | **Retain** behavioral |
| `ARCH-CLN_ZIP_PRUNER_PIPELINE` | **Retain** behavioral |
| `ARCH-CLN_ZIP_REPORTER` | **Retain** behavioral |

## Forbidden after build (rg deny list)

Old IMPL keys above (without `_RUBY` suffix) and any removed split artifacts. Allowlist: `tied-project/working/REQ-CLN_ZIP_{GO,TS}_SPINE/**` historical docs mentioning Wave B; this manifest file.

## `composed_with` retarget pairs (sample)

| Child | Update `composed_with` brownfield → |
| --- | --- |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_GO` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY_RUBY` |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY_RUBY` |
| (same pattern for all 11 IMPL families) | |