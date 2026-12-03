# composed_with retarget — Wave B

Replace brownfield Ruby IMPL token with `*_RUBY` in each row.

## Go (11)

- `IMPL-CLN_ZIP_ARGV_PRESCAN_GO`
- `IMPL-CLN_ZIP_COLOR_GO`
- `IMPL-CLN_ZIP_DRY_RUN_GO`
- `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO`
- `IMPL-CLN_ZIP_GITIGNORE_ENGINE_GO`
- `IMPL-CLN_ZIP_LIBRARY_LOAD_GO`
- `IMPL-CLN_ZIP_MACOS_BOUNDARY_GO`
- `IMPL-CLN_ZIP_PROCESS_HOOKS_GO`
- `IMPL-CLN_ZIP_PRUNER_PIPELINE_GO`
- `IMPL-CLN_ZIP_REPORTER_GO`
- `IMPL-CLN_ZIP_ZIP_IO_GO` → `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` only

## TypeScript (11)

- Same set as Go (`*_TS` filenames)
- `IMPL-CLN_ZIP_ZIP_IO_TS` → pruner + GO links unchanged except pruner → `_RUBY`

## Triad completion (build)

- `IMPL-CLN_ZIP_ARCHIVE_PROBE_TS`: add `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY_GO` to `composed_with` if missing after rename (optional hygiene).