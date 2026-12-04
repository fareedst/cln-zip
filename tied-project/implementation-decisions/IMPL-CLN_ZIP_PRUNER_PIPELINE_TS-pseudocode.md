# IMPL-CLN_ZIP_PRUNER_PIPELINE_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_PRUNER_PIPELINE_TS] [ARCH-CLN_ZIP_PRUNER_PIPELINE_TS] [REQ-CLN_ZIP_PRUNE_ENTRIES] [REQ-CLN_ZIP_SAFE_REPLACE] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] ZipTreePruner orchestrates plan raw copy validate install per archive.

## PRUNE_FILES

// [IMPL-CLN_ZIP_PRUNER_PIPELINE_TS] [ARCH-CLN_ZIP_PRUNER_PIPELINE_TS] [REQ-CLN_ZIP_PRUNE_ENTRIES] How: dedupe realpaths; per file pruneFile; summary; throw if failures.

INPUT:
  zipPaths string[]

PRE:
  at least one exclude rule at construct

OUTPUT:
  Promise void

POST:
  failures zero means resolve; else PruneError with count

EFFECTS:
  Async pipeline per path

FAILURE_MODES:
  empty list -> PruneError no ZIP files supplied

## PRUNE_FILE_REPLACE

// [IMPL-CLN_ZIP_PRUNER_PIPELINE_TS] [ARCH-CLN_ZIP_PRUNER_PIPELINE_TS] [IMPL-CLN_ZIP_ZIP_IO_TS] [REQ-CLN_ZIP_SAFE_REPLACE] How: buildWithClassifier; if changed and not dryRun lock stage rawCopyKept validate install.

INPUT:
  sourcePath string

PRE:
  rewrite.changed true
  dryRun false

OUTPUT:
  Promise void

EFFECTS:
  Async: lock mkdtemp raw copy validate installArchive

FAILURE_MODES:
  propagate from ZIP_IO or MACOS_BOUNDARY