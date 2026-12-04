# IMPL-CLN_ZIP_DRY_RUN_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_DRY_RUN_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] dryRun flag skips installArchive and raw copy while still emitting reporter and hook events.

## PRUNE_FILE_DRY_RUN_BRANCH

// [IMPL-CLN_ZIP_DRY_RUN_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES] How: after BUILD_REWRITE_PLAN when changed true and dryRun true report only without lock or staging.

INPUT:
  sourcePath string
  displayPath string
  dryRun boolean
  rewrite PlanResult

PRE:
  rewrite.changed true

OUTPUT:
  Promise void

POST:
  dryRun true means no withExclusiveLock no rawCopyKept no installArchive

EFFECTS:
  reporter and ProcessEvent zip_result with dryRun true

FAILURE_MODES:
  none on dry-run path